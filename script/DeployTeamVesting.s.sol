// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {TeamVestingWallet} from "../src/TeamVestingWallet.sol";
import {ChainlinkTeamVesting} from "../src/ChainlinkTeamVesting.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

contract DeployTeamVesting is Script, HelperConfig {
    using SafeCast for *;

    function run() external {
        deployContract();
        // Deploy the TeamVesting contract
    }

    function deployContract()
        public
        returns (ChainlinkTeamVesting, HelperConfig.NetworkConfig memory)
    {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
        vm.startBroadcast();
        ChainlinkTeamVesting chainlinkTeamVesting = new ChainlinkTeamVesting(
            config.beneficiary,
            config.startTimestamp,
            config.cliffSeconds,
            config.interval,
            config.durationSeconds,
            config.tokenAddress
        );
        vm.stopBroadcast();
        console.log(
            "ChainlinkTeamVesting deployed at:",
            address(chainlinkTeamVesting)
        );
        console.log("Token address:", config.tokenAddress);
        return (chainlinkTeamVesting, config);
    }
}
