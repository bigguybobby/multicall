// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Multicall — Batch multiple calls in one transaction
/// @notice Aggregate read/write calls. Supports try-aggregate for partial failures.
contract Multicall {
    struct Call {
        address target;
        bytes callData;
    }

    struct CallWithValue {
        address target;
        uint256 value;
        bytes callData;
    }

    struct Result {
        bool success;
        bytes returnData;
    }

    /// @notice Aggregate calls, revert on any failure
    function aggregate(Call[] calldata calls) external returns (uint256 blockNumber, bytes[] memory results) {
        blockNumber = block.number;
        results = new bytes[](calls.length);
        for (uint256 i; i < calls.length; i++) {
            require(calls[i].target != address(0), "zero target");
            (bool ok, bytes memory data) = calls[i].target.call(calls[i].callData);
            require(ok, "call failed");
            results[i] = data;
        }
    }

    /// @notice Try aggregate — returns success/failure per call, never reverts on call failure
    function tryAggregate(bool requireSuccess, Call[] calldata calls) external returns (Result[] memory results) {
        results = new Result[](calls.length);
        for (uint256 i; i < calls.length; i++) {
            require(calls[i].target != address(0), "zero target");
            (bool ok, bytes memory data) = calls[i].target.call(calls[i].callData);
            if (requireSuccess) require(ok, "call failed");
            results[i] = Result(ok, data);
        }
    }

    /// @notice Aggregate with ETH value per call
    function aggregateWithValue(CallWithValue[] calldata calls) external payable returns (bytes[] memory results) {
        results = new bytes[](calls.length);
        for (uint256 i; i < calls.length; i++) {
            require(calls[i].target != address(0), "zero target");
            (bool ok, bytes memory data) = calls[i].target.call{value: calls[i].value}(calls[i].callData);
            require(ok, "call failed");
            results[i] = data;
        }
        // Refund excess
        uint256 bal = address(this).balance;
        if (bal > 0) {
            (bool ok,) = msg.sender.call{value: bal}("");
            require(ok, "refund failed");
        }
    }

    /// @notice Get ETH balance of an address
    function getEthBalance(address addr) external view returns (uint256) {
        return addr.balance;
    }

    /// @notice Get current block number
    function getBlockNumber() external view returns (uint256) {
        return block.number;
    }

    /// @notice Get current block timestamp
    function getBlockTimestamp() external view returns (uint256) {
        return block.timestamp;
    }

    receive() external payable {}
}
