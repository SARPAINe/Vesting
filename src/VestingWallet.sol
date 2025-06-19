// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.30;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Context} from "@openzeppelin/contracts/utils/Context.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title VestingWallet
 * @dev A contract that allows for the vesting of ERC20 tokens over a specified duration.
 * The vesting schedule is linear.
 */
abstract contract VestingWallet is Context, Ownable {
    event ERC20Released(address indexed token, uint256 amount);

    uint256 private _erc20Released;
    uint64 private immutable i_start;
    uint64 private immutable i_duration;
    address private immutable i_tokenAddress;

    /**
     * @dev Sets the beneficiary (owner), the start timestamp and the vesting duration (in seconds) of the vesting
     * wallet.
     */
    constructor(
        address beneficiary,
        uint64 startTimestamp,
        uint64 durationSeconds,
        address _tokenAddress
    ) Ownable(beneficiary) {
        i_start = startTimestamp;
        i_duration = durationSeconds;
        i_tokenAddress = _tokenAddress;
    }

    /**
     * @dev Getter for the start timestamp.
     */
    function start() public view virtual returns (uint64) {
        return i_start;
    }

    /**
     * @dev Getter for the vesting duration.
     */
    function duration() public view virtual returns (uint64) {
        return i_duration;
    }

    /**
     * @dev Getter for the end timestamp.
     */
    function end() public view virtual returns (uint64);

    /**
     * @dev Amount of token already released
     */
    function released() public view virtual returns (uint256) {
        return _erc20Released;
    }

    /**
     * @dev Getter for the amount of releasable tokens.
     */
    function releasable() public view virtual returns (uint256) {
        return vestedAmount(uint64(block.timestamp)) - released();
    }

    /**
     * @dev Release the tokens that have already vested.
     *
     * Emits a {ERC20Released} event.
     */
    function release() public virtual {
        uint256 amount = releasable();
        _erc20Released += amount;
        emit ERC20Released(i_tokenAddress, amount);
        SafeERC20.safeTransfer(IERC20(i_tokenAddress), owner(), amount);
    }

    /**
     * @dev Calculates the amount of tokens that has already vested. Default implementation is a linear vesting curve.
     */
    function vestedAmount(
        uint64 timestamp
    ) public view virtual returns (uint256) {
        return
            _vestingSchedule(
                IERC20(i_tokenAddress).balanceOf(address(this)) + released(),
                timestamp
            );
    }

    /**
     * @dev Internal function that calculates the vesting schedule based on the total allocation and the current
     * timestamp.
     */
    function _vestingSchedule(
        uint256 _totalAllocation,
        uint64 timestamp
    ) internal view virtual returns (uint256);
}
