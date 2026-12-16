// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {IERC20Minimal} from "@uniswap/v4-core/src/interfaces/external/IERC20Minimal.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolManager} from "@uniswap/v4-core/src/PoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {IWETH} from "../src/interfaces/IWETH.sol";
import {SwapExecutor} from "../src/SwapExecutor.sol";

contract DemoScript is Script {
    address constant PM = 0x00B036B58a818B1BC34d502D3fE730Db729e62AC;
    address constant USDC = 0x31d0220469e10c4E71834a79b1f276d740d3768F;
    address constant WETH = 0x4200000000000000000000000000000000000006;
    address constant HOOK = 0x6924D761AF12964f18B92992f49916Fe96544080;
    uint160 constant SQRT_PRICE = 1446501726624926402955187851362304;

    function run() external {
        uint256 pk = vm.envUint("PK");
        vm.startBroadcast(pk);

        // 1. wrap ETH -> WETH
        IWETH(WETH).deposit{value: 0.006 ether}();

        // 2. deploy executor + approve hook for USDC fee pulls
        SwapExecutor exec = new SwapExecutor(IPoolManager(PM));
        exec.approveToken(USDC, HOOK, type(uint256).max);

        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(USDC),
            currency1: Currency.wrap(WETH),
            fee: 3000,
            tickSpacing: 60,
            hooks: IHooks(HOOK)
        });

        // 3. initialize pool USDC/WETH @ 3000
        IPoolManager(PM).initialize(key, SQRT_PRICE);

        // 4. wallet approves executor for both tokens
        IERC20Minimal(USDC).approve(address(exec), type(uint256).max);
        IERC20Minimal(WETH).approve(address(exec), type(uint256).max);

        // 5. add liquidity (~5 USDC side) in range tick-120..tick+120
        exec.addLiquidity(key, 196136, 196376, 7_607_460_228_891);

        // 6. swap 1 USDC -> WETH with opt-in fee (1% = 0.01 USDC)
        exec.swap(key, true, -1_000_000, true, 10_000, USDC);

        vm.stopBroadcast();
    }
}
