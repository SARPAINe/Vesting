// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {VestingWalletCliff} from "./VestingWalletCliff.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TeamVestingWallet is VestingWalletCliff {
    using SafeCast for uint256;
    using SafeCast for uint64;
    // Constants for the vesting schedule
    // CLIFF_SECONDS must be less than DURATION_SECONDS
    uint64 constant CLIFF_SECONDS = 12 * 30 days;
    uint64 constant DURATION_SECONDS = 24 * 30 days;

    address immutable i_tokenAddress;
    IERC20 private token;

    constructor(
        address beneficiary,
        uint64 startTimestamp, // e.g. block.timestamp
        address _tokenAddress
    )
        VestingWalletCliff(
            beneficiary,
            startTimestamp,
            DURATION_SECONDS,
            CLIFF_SECONDS,
            _tokenAddress
        ) // cliff = 12 months
    {
        token = IERC20(_tokenAddress);
    }

    function tokenAddress() public view returns (address) {
        return address(token);
    }

    /**
     * @dev Getter for the total allocation of the vesting wallet, which is the sum of the already released tokens and the
     * amount of tokens that can be released.
     */
    function totalAllocation() public view returns (uint256) {
        return released() + token.balanceOf(address(this));
    }

    /**
     * @dev Getter for the end timestamp.
     */
    function end() public view override returns (uint256) {
        return cliff() + duration();
    }

    function _vestingSchedule(
        uint256 _totalAllocation,
        uint64 timestamp
    ) internal view override returns (uint256) {
        uint64 _cliff = cliff().toUint64();
        uint64 _end = end().toUint64();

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
