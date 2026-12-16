// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockERC20} from "solmate/src/test/utils/mocks/MockERC20.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolManager} from "@uniswap/v4-core/src/PoolManager.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {Deployers} from "@uniswap/v4-core/test/utils/Deployers.sol";
import {HookMiner} from "@uniswap/v4-periphery/test/shared/HookMiner.sol";
import {GasPaymentHook} from "../src/GasPaymentHook.sol";

contract GasPaymentHookTest is Test, Deployers {
    MockERC20 usdc;
    MockERC20 weth;
    GasPaymentHook hook;
    uint24 constant FEE_BPS = 100; // 1%

    function setUp() public {
        manager = new PoolManager(address(this));
        usdc = new MockERC20("USD Coin", "USDC", 6);
        weth = new MockERC20("Wrapped Ether", "WETH", 18);

        // mine a hook address carrying BEFORE_SWAP_FLAG (1 << 7)
        uint160 flags = Hooks.BEFORE_SWAP_FLAG;
        bytes memory ctorArgs = abi.encode(manager, usdc, FEE_BPS);
        bytes memory creationCode = type(GasPaymentHook).creationCode;
        (address hookAddr, bytes32 salt) = HookMiner.find(address(this), flags, creationCode, ctorArgs);
        bytes memory fullCode = abi.encodePacked(creationCode, ctorArgs);
        assembly {
            hookAddr := create2(0, add(fullCode, 0x20), mload(fullCode), salt)
        }
        hook = GasPaymentHook(payable(hookAddr));
    }

    function _swapParams(int256 amountSpecified) internal pure returns (IPoolManager.SwapParams memory p) {
        p = IPoolManager.SwapParams({
            zeroForOne: true,
            amountSpecified: amountSpecified,
            sqrtPriceLimitX96: SQRT_PRICE_1_2
        });
    }

    function test_optIn_chargesUsdcFee() public {
        usdc.mint(address(this), 1e12); // 1M USDC
        usdc.approve(address(hook), type(uint256).max);
        uint256 hookBefore = usdc.balanceOf(address(hook));

        IPoolManager.SwapParams memory sp = _swapParams(-1000);
        vm.prank(address(manager));
        hook.beforeSwap(address(this), key, sp, abi.encode(true));

        // 1000 * 100 bps / 10000 = 10 USDC pulled from the swapper
        assertEq(usdc.balanceOf(address(hook)) - hookBefore, 10);
    }

    function test_noOptIn_noFee() public {
        MockERC20(address(usdc)).approve(address(hook), type(uint256).max);
        uint256 hookBefore = usdc.balanceOf(address(hook));

        IPoolManager.SwapParams memory sp = _swapParams(-1000);
        vm.prank(address(manager));
        hook.beforeSwap(address(this), key, sp, hex"");

        assertEq(usdc.balanceOf(address(hook)), hookBefore);
    }

    function test_onlyPoolManager() public {
        vm.expectRevert(GasPaymentHook.NotPoolManager.selector);
        hook.beforeSwap(address(this), key, _swapParams(-1000), abi.encode(true));
    }
}
