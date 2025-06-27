// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {TeamVestingWallet} from "../src/TeamVestingWallet.sol";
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
        returns (TeamVestingWallet, HelperConfig.NetworkConfig memory)
    {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
        // startBroadcast should be empty if signer should be set via --account
        vm.startBroadcast();
        TeamVestingWallet teamVestingWallet = new TeamVestingWallet(
            config.beneficiary,
            config.startTimestamp,
            config.cliffSeconds,
            config.interval,
            config.durationSeconds,
            config.tokenAddress
        );
        vm.stopBroadcast();
        console.log(
            "TeamVestingWallet deployed at:",
            address(teamVestingWallet)
        );
        console.log("Token address:", config.tokenAddress);
        return (teamVestingWallet, config);
    }
}
