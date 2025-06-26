// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {VestingWallet} from "./VestingWallet.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/automation/interfaces/AutomationCompatibleInterface.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

contract TeamVestingWallet is AutomationCompatibleInterface, VestingWallet {
    using SafeCast for *;
    /**
     * Errors
     */
    error TeamVestingWallet__CliffNotPassed();
    error TeamVestingWallet__AllTokensReleased();
    error TeamVestingWallet__TooEarly();

    // Constants for the vesting schedule
    // CLIFF_SECONDS must be less than DURATION_SECONDS
    uint64 immutable i_cliff;
    uint64 immutable i_interval;
    IERC20 private immutable i_token;
    uint64 public s_lastReleaseTime;
    uint64 public s_releasesDone;
    /**
     * Constants
     */
    uint64 public constant TOTAL_RELEASES = 24;

    constructor(
        address beneficiary,
        uint64 startTimestamp, // e.g. block.timestamp
        uint64 _cliff, // e.g. 24 * 30 days
        uint64 _interval, // e.g. 30 days
        uint64 _duration,
        address _tokenAddress
    ) VestingWallet(beneficiary, startTimestamp, _duration, _tokenAddress) {
        i_cliff = start() + _cliff;
        i_token = IERC20(_tokenAddress);
        i_interval = _interval;
    }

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
     * @dev Getter for the end timestamp.
     */
    function end() public view override returns (uint64) {
        return cliff() + duration();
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
            revert TeamVestingWallet__CliffNotPassed();
        }
        if (s_releasesDone >= TOTAL_RELEASES) {
            revert TeamVestingWallet__AllTokensReleased();
        }

        // Months since cliff
        uint64 elapsedTime = block.timestamp.toUint64() - cliff();
        uint64 totalPeriodsPassed = elapsedTime / i_interval;

        // Releases already done
        uint64 pendingReleases = totalPeriodsPassed > s_releasesDone
            ? totalPeriodsPassed - s_releasesDone
            : 0;

        // Cap to remaining releases
        uint64 remainingReleases = TOTAL_RELEASES - s_releasesDone;
        uint64 releasesToDo = pendingReleases > remainingReleases
            ? remainingReleases
            : pendingReleases;

        if (releasesToDo == 1) {
            revert TeamVestingWallet__TooEarly();
        }

        uint256 total = totalAllocation();
        uint256 amountPerRelease = total / TOTAL_RELEASES;
        uint256 totalToRelease = releasesToDo * amountPerRelease;

        s_releasesDone += releasesToDo;
        s_lastReleaseTime = cliff() + (s_releasesDone * i_interval);

        release(totalToRelease);
    }
}
