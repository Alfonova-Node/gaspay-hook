// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {IERC20Minimal} from "@uniswap/v4-core/src/interfaces/external/IERC20Minimal.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {MockERC20} from "solmate/src/test/utils/mocks/MockERC20.sol";
import {IWETH} from "../src/interfaces/IWETH.sol";
import {SwapExecutor} from "../src/SwapExecutor.sol";
import {GasPaymentHook} from "../src/GasPaymentHook.sol";

/// Plan B: same demo with a mintable mock USDC (Circle faucet unreachable).
contract DemoMockScript is Script {
    address constant PM = 0x00B036B58a818B1BC34d502D3fE730Db729e62AC;
    address constant WETH = 0x4200000000000000000000000000000000000006;
    address constant WALLET = 0x29Cfa0C550A8472CEc1E64A870152cc461e40999;
    address constant CREATE2_PROXY = 0x4e59b44847b379578588920cA78FbF26c0B4956C;
    uint160 constant SQRT_PRICE_USDC0 = 1446501726624926402955187851362304; // USDC=c0
    uint160 constant SQRT_PRICE_USDC1 = 4339505179874779662909440;          // USDC=c1

    event Deployed(address mock, address exec, address hook);

    function run() external returns (address mock, address exec_, address hook_) {
        uint256 pk = vm.envUint("PK");
        vm.startBroadcast(pk);

        // 1. wrap ETH -> WETH
        IWETH(WETH).deposit{value: 0.006 ether}();

        // 2. mock USDC, mint 1_000 to broadcaster
        MockERC20 usdc = new MockERC20("USD Coin", "USDC", 6);
        usdc.mint(WALLET, 1000e6);

        // 3. mine + deploy hook (BEFORE_SWAP flag) with mock payment token
        bytes memory ctorArgs = abi.encode(PM, address(usdc), uint256(100));
        bytes memory creationCode = abi.encodePacked(type(GasPaymentHook).creationCode, ctorArgs);
        bytes32 salt;
        address hookAddr;
        (hookAddr, salt) = _mineHook(creationCode);
        (bool ok,) = CREATE2_PROXY.call(abi.encodePacked(salt, creationCode));
        require(ok, "create2 failed");
        require(hookAddr.code.length > 0, "hook deploy failed");

        // 4. executor + approve hook for fee pulls
        SwapExecutor exec = new SwapExecutor(IPoolManager(PM));
        exec.approveToken(address(usdc), hookAddr, type(uint256).max);

        // 5. initialize pool with sorted currencies
        bool usdcIsC0 = address(usdc) < WETH;
        PoolKey memory key = PoolKey({
            currency0: usdcIsC0 ? Currency.wrap(address(usdc)) : Currency.wrap(WETH),
            currency1: usdcIsC0 ? Currency.wrap(WETH) : Currency.wrap(address(usdc)),
            fee: 3000,
            tickSpacing: 60,
            hooks: IHooks(hookAddr)
        });
        IPoolManager(PM).initialize(key, usdcIsC0 ? SQRT_PRICE_USDC0 : SQRT_PRICE_USDC1);

        // 6. wallet approves executor
        IERC20Minimal(address(usdc)).approve(address(exec), type(uint256).max);
        IERC20Minimal(WETH).approve(address(exec), type(uint256).max);

        // 7. add liquidity + swap
        if (usdcIsC0) {
            exec.addLiquidity(key, 196140, 196380, 7_607_460_228_891);
            // swap 1 USDC -> WETH, opt-in fee 1% = 0.01 USDC
            exec.swap(key, true, -1_000_000, true, 10_000, address(usdc));
        } else {
            exec.addLiquidity(key, -196380, -196140, 7_607_460_228_891);
            // sell 0.0005 WETH -> USDC (~1.5 USDC notional), fee 1% = 0.015 USDC
            exec.swap(key, false, -1_000_000, true, 10_000, address(usdc));
        }

        mock = address(usdc);
        exec_ = address(exec);
        hook_ = hookAddr;
        vm.stopBroadcast();

        emit Deployed(mock, exec_, hook_);
    }

    function _mineHook(bytes memory creationCode) internal returns (address, bytes32) {
        bytes32 codeHash = keccak256(creationCode);
        for (uint256 i = 0; i < 100_000; i++) {
            bytes32 s = bytes32(i);
            address a = address(uint160(uint256(keccak256(abi.encodePacked(bytes1(0xff), CREATE2_PROXY, s, codeHash)))));
            if ((uint160(a) & 0x3fff) == 0x80) return (a, s);
        }
        revert("no salt found");
    }
}
