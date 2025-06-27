// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {VestingWallet} from "./VestingWallet.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/automation/interfaces/AutomationCompatibleInterface.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

contract TeamVestingWallet is AutomationCompatibleInterface, VestingWallet {
    using SafeCast for uint256;

    // ───── Errors ─────
    error TeamVestingWallet__CliffNotPassed();
    error TeamVestingWallet__AllTokensReleased();
    error TeamVestingWallet__TooEarlyForNextRelease();

    // ───── Immutable Config ─────
    uint64 private immutable i_cliff;
    uint64 private immutable i_interval;
    IERC20 private immutable i_token;

    // ───── Mutable State ─────
    uint64 private s_lastReleaseTime;
    uint64 private s_releasesDone;

    uint64 private constant TOTAL_RELEASES = 24;

    constructor(
        address beneficiary,
        uint64 startTimestamp,
        uint64 cliffDuration,
        uint64 interval,
        uint64 duration,
        address token
    ) VestingWallet(beneficiary, startTimestamp, duration, token) {
        i_cliff = startTimestamp + cliffDuration;
        i_interval = interval;
        i_token = IERC20(token);
    }

    // ───── Public Views ─────

    /**
     * @dev returns the token address of the vesting wallet.
     * This is the address of the ERC20 token that is being vested.
     * @return The address of the token being vested.
     */
    function tokenAddress() public view returns (address) {
        return address(i_token);
    }

    /**
     * @dev Getter for the total allocation of the vesting wallet, which is the sum of the already released tokens and the
     * amount of tokens that can be released.
     */
    function totalAllocation() public view returns (uint256) {
        return released() + i_token.balanceOf(address(this));
    }

    /**
     * @dev Getter for the interval between releases.
     * This is the time period after which tokens are released.
     * @return The interval in seconds.
     */
    function getInterval() public view returns (uint64) {
        return i_interval;
    }

    /**
     * @dev Getter for the end timestamp.
     */
    function end() public view override returns (uint64) {
        return cliff() + getDuration();
    }

    /**
     * @dev Getter for the cliff timestamp.
     */
    function cliff() public view returns (uint64) {
        return i_cliff;
    }

    /**
     * @dev Getter for the amount of vested tokens at a given timestamp.
     * @param timestamp The timestamp to check the vested amount for.
     * @param _totalAllocation The total allocation of the vesting wallet.
     */
    function _vestingSchedule(
        uint256 _totalAllocation,
        uint64 timestamp
    ) internal view override returns (uint256) {
        uint64 _cliff = cliff();
        uint64 _end = end();

        if (timestamp < _cliff) {
            return 0;
        } else if (timestamp >= _end) {
            return _totalAllocation;
        } else {
            // Vest linearly only between cliff and end
            uint64 vestedTime = timestamp - _cliff;
            uint64 vestingDuration = _end - _cliff;
            return (_totalAllocation * vestedTime) / vestingDuration;
        }
    }

    // ───── Chainlink Keepers ─────

    /**
     * @notice Check whether it's time to release tokens
     * @dev Called off-chain by Chainlink nodes
     * @return upkeepNeeded Whether the upkeep is needed
     * @return performData Data to pass to performUpkeep, can be empty
     * @dev The upkeep is needed if:
     * - The cliff has passed (current timestamp >= cliff)
     * - There are remaining releases (s_releasesDone < TOTAL_RELEASES)
     * - The time for the next release has come (current timestamp >= lastReleaseTime + i_interval)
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
    function performUpkeep(bytes calldata) external {
        uint64 currentTimestamp = block.timestamp.toUint64(); // Read timestamp once

        uint64 cliffTime = cliff();
        if (currentTimestamp < cliffTime) {
            revert TeamVestingWallet__CliffNotPassed();
        }

        uint64 releasesDone = s_releasesDone;
        if (releasesDone >= TOTAL_RELEASES) {
            revert TeamVestingWallet__AllTokensReleased();
        }

        // Months since cliff
        uint64 elapsedTime = currentTimestamp - cliffTime;
        uint64 totalPeriodsPassed = elapsedTime / i_interval;

        // Releases pending calculation
        uint64 pendingReleases = totalPeriodsPassed > releasesDone
            ? totalPeriodsPassed - releasesDone
            : 0;

        // Cap to remaining releases
        uint64 remainingReleases = TOTAL_RELEASES - releasesDone;
        uint64 releasesToDo = pendingReleases > remainingReleases
            ? remainingReleases
            : pendingReleases;

        if (releasesToDo == 0) {
            revert TeamVestingWallet__TooEarlyForNextRelease();
        }

        uint256 totalReleaseAmount = (releasesToDo * totalAllocation()) /
            TOTAL_RELEASES;

        s_releasesDone = releasesDone + releasesToDo;
        s_lastReleaseTime = cliffTime + (s_releasesDone * i_interval);

        release(totalReleaseAmount);
    }
}
