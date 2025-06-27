// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Script} from "forge-std/Script.sol";
import {TeamVestingWallet} from "../src/TeamVestingWallet.sol";
import {BJITCoin} from "../test/mocks/BJITCoin_Mock.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

abstract contract Constants {
    uint64 public constant ONE_MINUTE = 1 minutes;
    uint64 public constant FIVE_MINUTES = 5 minutes;
    uint64 public constant TWENTY_FOUR_MINUTES = 24 minutes;
    uint64 public constant ONE_MONTH = 30 days;
    uint64 public constant ONE_YEAR = 12 * ONE_MONTH;
    uint64 public constant TWO_YEARS = 2 * ONE_YEAR;
    uint64 public constant HALF_HOUR = 30 minutes;
    uint64 public constant TEN_MINUTES = 10 minutes;
    uint64 public constant FOUR_HOURS = 4 hours;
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
        uint64 interval;
        address account;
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
                durationSeconds: TWO_YEARS,
                cliffSeconds: ONE_YEAR,
                tokenAddress: address(token),
                interval: ONE_MONTH,
                account: vm.envAddress("TOKEN_OWNER")
            });
    }

    function getSepoliaConfig() public view returns (NetworkConfig memory) {
        if (localNetworkConfig.tokenAddress != address(0)) {
            return localNetworkConfig;
        }
        address tokenAddress = vm.envAddress("SEPOLIA_TOKEN_ADDRESS");
        return
            NetworkConfig({
                beneficiary: vm.envAddress("BENEFICIARY"),
                startTimestamp: block.timestamp.toUint64(),
                account: vm.envAddress("TOKEN_OWNER"),
                // fork testing & deployment
                durationSeconds: TWO_YEARS,
                cliffSeconds: ONE_YEAR,
                tokenAddress: tokenAddress,
                interval: ONE_MONTH
                // manual short testing
                // durationSeconds: TWENTY_FOUR_MINUTES,
                // cliffSeconds: FIVE_MINUTES,
                // tokenAddress: tokenAddress,
                // interval: ONE_MINUTE
                // manual long testing
                // durationSeconds: FOUR_HOURS,
                // cliffSeconds: HALF_HOUR,
                // tokenAddress: tokenAddress,
                // interval: TEN_MINUTES
            });
    }

    function getMainnetConfig() public view returns (NetworkConfig memory) {
        address tokenAddress = vm.envAddress("MAINNET_TOKEN_ADDRESS");
        return
            NetworkConfig({
                beneficiary: vm.envAddress("MAINNET_MULTISIG_BENEFICIARY"),
                startTimestamp: block.timestamp.toUint64(),
                durationSeconds: TWO_YEARS,
                cliffSeconds: ONE_YEAR,
                tokenAddress: tokenAddress,
                interval: ONE_MONTH,
                account: vm.envAddress("MAINNET_OWNER")
            });
    }

    function getConfig() public returns (NetworkConfig memory) {
        if (block.chainid == 11155111) {
            return getSepoliaConfig();
        } else if (block.chainid == 31337) {
            return getOrCreateAnvilConfig();
        } else if (block.chainid == 1) {
            return getMainnetConfig();
        } else {
            revert HelperConfig__InvalidNetwork(block.chainid);
        }
    }
}
