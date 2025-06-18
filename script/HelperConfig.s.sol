// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Script} from "forge-std/Script.sol";
import {TeamVestingWallet} from "../src/TeamVestingWallet.sol";
import {BJITCoin} from "../test/mocks/BJITCoin_Mock.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

abstract contract Constants {
    uint64 public constant DURATION_SECONDS = 24 * 30 days;
    uint64 public constant CLIFF_SECONDS = 12 * 30 days;
}

contract HelperConfig is Script, Constants {
    error HelperConfig__InvalidNetwork(uint256);

    using SafeCast for *;

    struct NetworkConfig {
        address beneficiary;
        uint64 startTimestamp;
        uint64 durationSeconds;
        uint64 cliffSeconds;
        address tokenAddress;
    }

    NetworkConfig public localNetworkConfig;

    function getOrCreateAnvilConfig() public returns (NetworkConfig memory) {
        if (localNetworkConfig.tokenAddress != address(0)) {
            return localNetworkConfig;
        }
        vm.startBroadcast();
        BJITCoin token = new BJITCoin(vm.envAddress("TOKEN_OWNER"));
        vm.stopBroadcast();
        return
            NetworkConfig({
                beneficiary: vm.envAddress("BENEFICIARY"),
                startTimestamp: block.timestamp.toUint64(),
                durationSeconds: DURATION_SECONDS,
                cliffSeconds: CLIFF_SECONDS,
                tokenAddress: address(token)
            });
    }

    function getSepoliaConfig() public returns (NetworkConfig memory) {
        if (localNetworkConfig.tokenAddress != address(0)) {
            return localNetworkConfig;
        }
        vm.startBroadcast();
        BJITCoin token = new BJITCoin(vm.envAddress("TOKEN_OWNER"));
        vm.stopBroadcast();
        return
            NetworkConfig({
                beneficiary: vm.envAddress("BENEFICIARY"),
                startTimestamp: block.timestamp.toUint64(),
                durationSeconds: DURATION_SECONDS,
                cliffSeconds: CLIFF_SECONDS,
                tokenAddress: address(token)
            });
    }

    function getConfig() public returns (NetworkConfig memory) {
        if (block.chainid == 11155111) {
            return getSepoliaConfig();
        } else if (block.chainid == 31337) {
            return getOrCreateAnvilConfig();
        } else {
            revert HelperConfig__InvalidNetwork(block.chainid);
        }
    }
}
