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
        vm.startBroadcast();
        TeamVestingWallet teamVesting = new TeamVestingWallet(
            config.beneficiary,
            block.timestamp.toUint64(),
            config.tokenAddress
        );
        vm.stopBroadcast();
        console.log("TeamVesting deployed at:", address(teamVesting));
        console.log("Token address:", config.tokenAddress);
        return (teamVesting, config);
    }
}
