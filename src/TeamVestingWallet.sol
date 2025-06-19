// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {VestingWallet} from "./VestingWallet.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TeamVestingWallet is VestingWallet {
    // Constants for the vesting schedule
    // CLIFF_SECONDS must be less than DURATION_SECONDS
    uint64 constant CLIFF_SECONDS = 12 * 30 days;
    uint64 constant DURATION_SECONDS = 24 * 30 days;

    uint64 private immutable i_cliff;
    IERC20 private immutable i_token;

    constructor(
        address beneficiary,
        uint64 startTimestamp, // e.g. block.timestamp
        address _tokenAddress
    )
        VestingWallet(
            beneficiary,
            startTimestamp,
            DURATION_SECONDS,
            _tokenAddress
        )
    {
        i_cliff = start() + CLIFF_SECONDS;
        i_token = IERC20(_tokenAddress);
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
}
