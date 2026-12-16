// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {IERC20Minimal} from "@uniswap/v4-core/src/interfaces/external/IERC20Minimal.sol";
import {TickMath} from "@uniswap/v4-core/src/libraries/TickMath.sol";

/// @notice Self-contained executor: pulls funds from user, swaps through
///         the hook (fee charged from executor), settles, sends output to user.
contract SwapExecutor {
    IPoolManager public immutable manager;

    error NotManager();

    struct SwapData {
        PoolKey key;
        bool zeroForOne;
        int256 amountSpecified;
        bool optIn;
        address user;
        uint256 preFee;
        address feeToken; // hook payment token (fee currency)
    }

    struct LiqData {
        PoolKey key;
        int24 tickLower;
        int24 tickUpper;
        int256 liquidity;
        address user;
    }

    constructor(IPoolManager _manager) {
        manager = _manager;
    }

    /// @notice grant allowance from this contract to a spender (e.g. the fee-charging hook)
    function approveToken(address token, address spender, uint256 amount) external {
        IERC20Minimal(token).approve(spender, amount);
    }

    /// user must approve this contract for the input token (+ fee token).
    /// preFee = expected hook fee pulled from this contract during beforeSwap
    function swap(PoolKey calldata key, bool zeroForOne, int256 amountSpecified, bool optIn, uint256 preFee, address feeToken) external {
        manager.unlock(abi.encode(uint8(1), abi.encode(SwapData(key, zeroForOne, amountSpecified, optIn, msg.sender, preFee, feeToken))));
    }

    function addLiquidity(PoolKey calldata key, int24 tickLower, int24 tickUpper, int256 liquidity) external {
        manager.unlock(abi.encode(uint8(2), abi.encode(LiqData(key, tickLower, tickUpper, liquidity, msg.sender))));
    }

    function unlockCallback(bytes calldata raw) external returns (bytes memory) {
        if (msg.sender != address(manager)) revert NotManager();
        (uint8 tag, bytes memory payload) = abi.decode(raw, (uint8, bytes));
        if (tag == 1) _doSwap(abi.decode(payload, (SwapData)));
        else _doLiquidity(abi.decode(payload, (LiqData)));
        return hex"";
    }

    function _doSwap(SwapData memory d) internal {
        // pre-pull input (swap currency) and fee (hook payment token) from user
        Currency inputC = d.zeroForOne ? d.key.currency0 : d.key.currency1;
        uint256 input = uint256(-int256(d.amountSpecified));
        IERC20Minimal(Currency.unwrap(inputC)).transferFrom(d.user, address(this), input);
        if (d.preFee > 0) {
            IERC20Minimal(d.feeToken).transferFrom(d.user, address(this), d.preFee);
        }

        uint160 limit = d.zeroForOne ? TickMath.MIN_SQRT_PRICE + 1 : TickMath.MAX_SQRT_PRICE - 1;
        BalanceDelta delta = manager.swap(
            d.key,
            IPoolManager.SwapParams({
                zeroForOne: d.zeroForOne,
                amountSpecified: d.amountSpecified,
                sqrtPriceLimitX96: limit
            }),
            d.optIn ? abi.encode(true) : new bytes(0)
        );
        if (d.zeroForOne) {
            // input currency0, output currency1
            uint256 owed0 = uint256(-int256(delta.amount0()));
            manager.sync(d.key.currency0);
            IERC20Minimal(Currency.unwrap(d.key.currency0)).transfer(address(manager), owed0);
            manager.settle();
            int256 out1 = delta.amount1();
            if (out1 > 0) manager.take(d.key.currency1, d.user, uint256(out1));
        } else {
            // input currency1, output currency0
            uint256 owed1 = uint256(-int256(delta.amount1()));
            manager.sync(d.key.currency1);
            IERC20Minimal(Currency.unwrap(d.key.currency1)).transfer(address(manager), owed1);
            manager.settle();
            int256 out0 = delta.amount0();
            if (out0 > 0) manager.take(d.key.currency0, d.user, uint256(out0));
        }
    }

    function _doLiquidity(LiqData memory d) internal {
        (BalanceDelta delta, ) = manager.modifyLiquidity(
            d.key,
            IPoolManager.ModifyLiquidityParams({
                tickLower: d.tickLower,
                tickUpper: d.tickUpper,
                liquidityDelta: d.liquidity,
                salt: 0
            }),
            hex""
        );
        if (delta.amount0() < 0) {
            uint256 owed0 = uint256(-int256(delta.amount0()));
            manager.sync(d.key.currency0);
            IERC20Minimal(Currency.unwrap(d.key.currency0)).transferFrom(d.user, address(manager), owed0);
            manager.settle();
        } else if (delta.amount0() > 0) {
            manager.take(d.key.currency0, d.user, uint256(int256(delta.amount0())));
        }
        if (delta.amount1() < 0) {
            uint256 owed1 = uint256(-int256(delta.amount1()));
            manager.sync(d.key.currency1);
            IERC20Minimal(Currency.unwrap(d.key.currency1)).transferFrom(d.user, address(manager), owed1);
            manager.settle();
        } else if (delta.amount1() > 0) {
            manager.take(d.key.currency1, d.user, uint256(int256(delta.amount1())));
        }
    }
}
