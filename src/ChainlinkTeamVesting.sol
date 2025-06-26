// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {TeamVestingWallet} from "./TeamVestingWallet.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/automation/interfaces/AutomationCompatibleInterface.sol";

contract ChainlinkTeamVesting is
    TeamVestingWallet,
    AutomationCompatibleInterface
{
    /**
     * Errors
     */
    error ChainlinkTeamVesting__CliffNotPassed();
    error ChainlinkTeamVesting__AllTokensReleased();
    error ChainlinkTeamVesting__TooEarly();

    /**
     * Constants
     */
    uint256 public constant TOTAL_RELEASES = 24;
    /**
     * State variables
     */
    uint64 public immutable i_interval;
    uint256 public s_lastReleaseTime;
    uint256 public s_releasesDone;

    constructor(
        address beneficiary,
        uint64 startTimestamp,
        uint64 cliffSeconds,
        uint64 interval,
        uint64 duration,
        address token
    )
        TeamVestingWallet(
            beneficiary,
            startTimestamp,
            cliffSeconds,
            duration,
            token
        )
    {
        s_lastReleaseTime = cliff();
        i_interval = interval;
        // i_duration = duration;
    }

    /**
     * @notice Check whether it's time to release tokens
     * @dev Called off-chain by Chainlink nodes
     */
    function checkUpkeep(
        bytes calldata
    ) external view returns (bool upkeepNeeded, bytes memory) {
        bool cliffPassed = block.timestamp >= cliff();
        bool hasRemaining = s_releasesDone < TOTAL_RELEASES;
        bool timeForNext = block.timestamp >= (s_lastReleaseTime + i_interval);

        upkeepNeeded = cliffPassed && hasRemaining && timeForNext;
        return (upkeepNeeded, "0x");
    }

    /**
     * @notice Performs token release
     * @dev Called on-chain by Chainlink node
     */
    function performUpkeep(bytes calldata) external override {
        if (block.timestamp < cliff()) {
            revert ChainlinkTeamVesting__CliffNotPassed();
        }
        if (s_releasesDone >= TOTAL_RELEASES) {
            revert ChainlinkTeamVesting__AllTokensReleased();
        }

        // Months since cliff
        uint256 elapsedTime = block.timestamp - cliff();
        uint256 totalPeriodsPassed = elapsedTime / i_interval;

        // Releases already done
        uint256 pendingReleases = totalPeriodsPassed > s_releasesDone
            ? totalPeriodsPassed - s_releasesDone
            : 0;

        // Cap to remaining releases
        uint256 remainingReleases = TOTAL_RELEASES - s_releasesDone;
        uint256 releasesToDo = pendingReleases > remainingReleases
            ? remainingReleases
            : pendingReleases;

        if (releasesToDo == 0) {
            revert ChainlinkTeamVesting__TooEarly();
        }

        uint256 total = totalAllocation();
        uint256 amountPerRelease = total / TOTAL_RELEASES;
        uint256 totalToRelease = releasesToDo * amountPerRelease;

        s_releasesDone += releasesToDo;
        s_lastReleaseTime = cliff() + (s_releasesDone * i_interval);

        release(totalToRelease);
    }
}
