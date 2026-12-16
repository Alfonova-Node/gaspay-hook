// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {BalanceDelta, BalanceDeltaLibrary} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {IERC20Minimal} from "@uniswap/v4-core/src/interfaces/external/IERC20Minimal.sol";

/// @title GasPaymentHook
/// @notice Lets swappers pay their swap fee in USDC instead of the pool's
///         native fee currency — "USDC-native gas" for the Superchain.
/// @dev User approves this hook for USDC once, then swaps with
///      `hookData = abi.encode(true)` to opt in to USDC fee payment.
contract GasPaymentHook is IHooks {
    IPoolManager public immutable poolManager;
    IERC20Minimal public immutable paymentToken;
    uint256 public immutable feeBps; // fee in basis points of swap notional

    event GasFeeCharged(address indexed swapper, uint256 usdcFee);

    error NotPoolManager();
    error InvalidPermissions();
    error TransferFailed();

    modifier onlyPoolManager() {
        if (msg.sender != address(poolManager)) revert NotPoolManager();
        _;
    }

    constructor(IPoolManager _poolManager, IERC20Minimal _paymentToken, uint256 _feeBps) {
        poolManager = _poolManager;
        paymentToken = _paymentToken;
        feeBps = _feeBps;
        Hooks.Permissions memory perms = hookPermissions();
        Hooks.validateHookPermissions(IHooks(address(this)), perms);
    }

    /// @notice only beforeSwap enabled
    function hookPermissions() public pure returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: false,
            afterInitialize: false,
            beforeAddLiquidity: false,
            afterAddLiquidity: false,
            beforeRemoveLiquidity: false,
            afterRemoveLiquidity: false,
            beforeSwap: true,
            afterSwap: false,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    /// @notice Charge the USDC fee up-front when the swapper opts in
    function beforeSwap(
        address sender,
        PoolKey calldata,
        IPoolManager.SwapParams calldata swapParams,
        bytes calldata hookData
    ) external onlyPoolManager returns (bytes4, BeforeSwapDelta, uint24) {
        // hookData: abi.encode(true) = pay fee in USDC
        bool optIn = hookData.length == 32 && abi.decode(hookData, (bool));
        if (!optIn) return (IHooks.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);

        // amountSpecified < 0 => exactInput (notional = |amount|); > 0 => exactOutput
        uint256 notional = swapParams.amountSpecified < 0
            ? uint256(-swapParams.amountSpecified)
            : uint256(swapParams.amountSpecified);
        uint256 fee = (notional * feeBps) / 10_000;
        if (fee > 0) {
            // sender must have approved this hook for USDC
            bool ok = paymentToken.transferFrom(sender, address(this), fee);
            if (!ok) revert TransferFailed();
            emit GasFeeCharged(sender, fee);
        }
        return (IHooks.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);
    }

    // --- unsupported hooks: PoolManager only calls enabled permissions ---
    function beforeAddLiquidity(address, PoolKey calldata, IPoolManager.ModifyLiquidityParams calldata, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4)
    {
        return IHooks.beforeAddLiquidity.selector;
    }

    function afterAddLiquidity(
        address,
        PoolKey calldata,
        IPoolManager.ModifyLiquidityParams calldata,
        BalanceDelta,
        BalanceDelta,
        bytes calldata
    ) external onlyPoolManager returns (bytes4, BalanceDelta) {
        return (IHooks.afterAddLiquidity.selector, BalanceDeltaLibrary.ZERO_DELTA);
    }

    function beforeRemoveLiquidity(address, PoolKey calldata, IPoolManager.ModifyLiquidityParams calldata, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4)
    {
        return IHooks.beforeRemoveLiquidity.selector;
    }

    function afterRemoveLiquidity(
        address,
        PoolKey calldata,
        IPoolManager.ModifyLiquidityParams calldata,
        BalanceDelta,
        BalanceDelta,
        bytes calldata
    ) external onlyPoolManager returns (bytes4, BalanceDelta) {
        return (IHooks.afterRemoveLiquidity.selector, BalanceDeltaLibrary.ZERO_DELTA);
    }

    // --- unsupported hooks: PoolManager only calls enabled permissions ---
    function afterSwap(address, PoolKey calldata, IPoolManager.SwapParams calldata, BalanceDelta, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4, int128)
    {
        return (IHooks.afterSwap.selector, 0);
    }

    function beforeDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4)
    {
        return IHooks.beforeDonate.selector;
    }

    function afterDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4)
    {
        return IHooks.afterDonate.selector;
    }

    function beforeInitialize(address, PoolKey calldata, uint160) external onlyPoolManager returns (bytes4) {
        return IHooks.beforeInitialize.selector;
    }

    function afterInitialize(address, PoolKey calldata, uint160, int24) external onlyPoolManager returns (bytes4) {
        return IHooks.afterInitialize.selector;
    }

    receive() external payable {}
}
