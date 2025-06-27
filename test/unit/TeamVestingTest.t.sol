// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test} from "forge-std/Test.sol";
import {TeamVestingWallet} from "../../src/TeamVestingWallet.sol";
import {DeployTeamVesting} from "../../script/DeployTeamVesting.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {console} from "forge-std/console.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {VestingWallet} from "../../src/VestingWallet.sol";

contract TeamVestingTest is Test {
    event ERC20Released(address indexed token, uint256 amount);

    TeamVestingWallet vesting;
    HelperConfig.NetworkConfig config;
    IERC20 token;

    uint64 constant DURATION = 24 * 30 days;
    uint64 constant CLIFF = 12 * 30 days;
    uint256 private constant ALLOCATION = 7_500_000_000 * 10 ** 18; // 7.5B tokens
    uint256 private constant TOTAL_SUPPLY = 50_000_000_000 * 10 ** 18; // 50 billion tokens
    uint64 startTimestamp;

    function setUp() public {
        DeployTeamVesting deployerScript = new DeployTeamVesting();
        (vesting, config) = deployerScript.deployContract();
        console.log("cliff from config:", config.cliffSeconds);
        startTimestamp = config.startTimestamp; // Start in the future
        // Fund the vesting contract
        token = IERC20(config.tokenAddress);
        vm.prank(config.account);
        token.transfer(address(vesting), ALLOCATION);
    }

    function testBeneficiaryIsSetCorrectly() public view {
        assertEq(vesting.owner(), vm.envAddress("BENEFICIARY"));
    }

    function testStartIsSetCorrectly() public view {
        assertEq(vesting.start(), startTimestamp);
    }

    function testDurationIsSetCorrectly() public view {
        assertEq(vesting.getDuration(), DURATION);
    }

    function testCliffIsSetCorrectly() public view {
        console.log("Start timestamp:", startTimestamp);
        console.log("Cliff:", config.cliffSeconds);
        assertEq(vesting.cliff(), startTimestamp + CLIFF);
    }

    function testEndIsSetCorrectly() public view {
        assertEq(vesting.end(), vesting.cliff() + vesting.getDuration());
    }

    function testTokenAddressIsSetCorrectly() public view {
        assertEq(vesting.tokenAddress(), config.tokenAddress);
    }

    function testGetIntervalIsSetCorrectly() public view {
        assertEq(vesting.getInterval(), 30 days);
    }

    function testCannotVestBeforeCliff() public view {
        uint256 vested = vesting.releasable();
        assertEq(vested, 0);
    }

    function testTokenBalanceAfterTransferingTokenToVestingContract()
        public
        view
    {
        uint256 ownerBalance;
        if (block.chainid == 1) {
            ownerBalance = token.balanceOf(vm.envAddress("MAINNET_OWNER"));
        } else {
            ownerBalance = token.balanceOf(vm.envAddress("TOKEN_OWNER"));
        }
        uint256 vestingBalance = token.balanceOf(address(vesting));
        console.log("vestingBalance:", vestingBalance);
        console.log("ownerBalance:", ownerBalance);
        assertEq(ownerBalance, TOTAL_SUPPLY - ALLOCATION);
        // assertEq(vestingBalance, ALLOCATION);
    }

    function testTotalAllocation() public view {
        uint256 ownerBalance;
        if (block.chainid == 1) {
            ownerBalance = token.balanceOf(vm.envAddress("MAINNET_OWNER"));
        } else {
            ownerBalance = token.balanceOf(vm.envAddress("TOKEN_OWNER"));
        }
        uint256 vestingBalance = token.balanceOf(address(vesting));
        assertEq(ownerBalance, TOTAL_SUPPLY - ALLOCATION);
        assertEq(vestingBalance, ALLOCATION);
        uint256 totalAllocation = vesting.totalAllocation();
        assertEq(totalAllocation, ALLOCATION);
    }

    function testReleasableAtCliff() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF); // Warp to just after cliff
        uint256 vested = vesting.releasable() / 1e18; // Convert to human-readable format
        // Should have vested 1/12 of the allocation (7.5B / 12 months)
        assertEq(vested, 0);
    }

    function testReleasableAtMonth1() public {
        // At cliff
        vm.warp(vesting.start() + CLIFF + 30 days); // Warp to just after cliff
        uint256 vested = vesting.releasable() / 1e18; // Convert to human-readable format
        // Should have vested 1/12 of the allocation (7.5B / 12 months)
        assertEq(vested, ALLOCATION / 1e18 / 24);
    }

    function testReleaseAtMonth1() public {
        // At cliff
        vm.warp(vesting.start() + CLIFF + 30 days); // Warp to just after cliff
        address beneficiary = vm.envAddress("BENEFICIARY");
        uint256 initialBalance = token.balanceOf(beneficiary);
        vesting.performUpkeep(""); // Simulate Chainlink node calling performUpkeep
        uint256 newBalance = token.balanceOf(beneficiary);
        // Should have released 1/12 of the allocation (7.5B / 12 months)
        assertEq(newBalance - initialBalance, ALLOCATION / 24);
    }

    function testReleasableAtMonth12() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF + 12 * 30 days); // Warp to just after cliff
        uint256 vested = vesting.releasable() / 1e18; // Convert to human-readable format
        // Should have vested 1/12 of the allocation (7.5B / 12 months)
        assertEq(vested, ALLOCATION / 1e18 / 2);
    }

    function testReleaseAtMonth12() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF + 12 * 30 days); // Warp to just after cliff
        address beneficiary = vm.envAddress("BENEFICIARY");
        uint256 initialBalance = token.balanceOf(beneficiary);
        vesting.performUpkeep("");
        uint256 newBalance = token.balanceOf(beneficiary);
        // Should have released 1/12 of the allocation (7.5B / 12 months)
        assertEq(newBalance - initialBalance, ALLOCATION / 2);
    }

    function testReleasedAmount() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF + 24 * 30 days); // Warp to just after cliff
        vesting.performUpkeep("");

        uint256 released = vesting.released() / 1e18; // Convert to human-readable format
        // Should have released 1/12 of the allocation (7.5B / 12 months)
        assertEq(released, ALLOCATION / 1e18);
    }

    function testVestedAmount() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF + 24 * 30 days); // Warp to just after cliff
        // vesting.release();
        uint256 vested = vesting.vestedAmount(uint64(block.timestamp)) / 1e18; // Convert to human-readable format
        // Should have vested 1/12 of the allocation (7.5B / 12 months)
        assertEq(vested, ALLOCATION / 1e18);
    }

    function testReleaseEmitsEvent() public {
        // At cliff
        vm.warp(startTimestamp + CLIFF + 30 days); // Warp to just after cliff
        vm.expectEmit(true, true, false, false);
        emit ERC20Released(address(token), ALLOCATION / 24);
        vesting.performUpkeep("");
    }

    function testCheckUpkeepReturnsFalseIfCliffNotPassed() public view {
        (bool upkeepNeeded, ) = vesting.checkUpkeep("");
        assertFalse(upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfTimeForNextReleaseNotReached()
        public
    {
        vm.warp(startTimestamp + CLIFF + 30 days); // Warp to just before next release
        (bool upkeepNeeded, ) = vesting.checkUpkeep("");
        assertTrue(upkeepNeeded);
        vesting.performUpkeep(""); // Perform the upkeep to release tokens
        assertEq(
            token.balanceOf(vm.envAddress("BENEFICIARY")),
            ALLOCATION / 24
        );
        vm.warp(startTimestamp + CLIFF + 30 days + 29 days); // Warp to just before next release
        (upkeepNeeded, ) = vesting.checkUpkeep("");
        assertFalse(upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfTotalReleasesDone() public {
        vm.warp(startTimestamp + CLIFF); // Warp to just before last release
        for (uint256 i = 1; i <= 24; i++) {
            vm.warp(startTimestamp + CLIFF + (i * 30 days)); // Warp to each release time
            vesting.performUpkeep(""); // Perform the upkeep to release tokens
        }
        (bool upkeepNeeded, ) = vesting.checkUpkeep(""); // Check upkeep after all releases
        assertFalse(upkeepNeeded);
    }

    function testPerformUpkeepRevertsIfCliffNotPassed() public {
        vm.expectRevert(
            TeamVestingWallet.TeamVestingWallet__CliffNotPassed.selector
        );
        vesting.performUpkeep("");
    }

    function testPerformUpkeepRevertsIfTotalReleasesDone() public {
        vm.warp(startTimestamp + CLIFF); // Warp to just before last release
        for (uint256 i = 1; i <= 24; i++) {
            vm.warp(startTimestamp + CLIFF + (i * 30 days)); // Warp to each release time
            vesting.performUpkeep(""); // Perform the upkeep to release tokens
        }
        vm.expectRevert(
            TeamVestingWallet.TeamVestingWallet__AllTokensReleased.selector
        );
        vesting.performUpkeep("");
    }

    function testPerformUpkeepRevertsIfReleasesToDoIsZero() public {
        vm.warp(startTimestamp + CLIFF + 30 days); // Warp to just after cliff
        vesting.performUpkeep(""); // Perform the upkeep to release tokens
        vm.expectRevert(
            TeamVestingWallet.TeamVestingWallet__TooEarlyForNextRelease.selector
        );

        vesting.performUpkeep(""); // Try to perform upkeep again, should revert
        vm.warp(startTimestamp + CLIFF + 60 days);
        vesting.performUpkeep(""); // Perform the upkeep to release tokens
    }

    function testPerformUpkeepReleasesTokenAtAFixedRate() public {
        vm.warp(startTimestamp + CLIFF); // Warp to just after cliff
        uint256 initialBalance = token.balanceOf(vm.envAddress("BENEFICIARY"));
        vm.warp(startTimestamp + CLIFF + 36 days); // Warp to each release time
        vesting.performUpkeep(""); // Perform the upkeep to release tokens
        uint256 newBalance = token.balanceOf(vm.envAddress("BENEFICIARY"));
        assertEq(newBalance - initialBalance, (ALLOCATION / 24));
    }
}
