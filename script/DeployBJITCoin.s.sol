// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {BJITCoin} from "../test/mocks/BJITCoin_Mock.sol";

contract DeployBJITCoin is Script {
    function run() external {
        deployContract();
    }

    function deployContract() public returns (BJITCoin) {
        vm.startBroadcast();
        BJITCoin bjitCoin = new BJITCoin(vm.envAddress("TOKEN_OWNER"));
        vm.stopBroadcast();
        console.log("BJITCoin deployed at:", address(bjitCoin));
        return bjitCoin;
    }
}
