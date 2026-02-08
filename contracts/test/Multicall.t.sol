// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Multicall.sol";

contract Target {
    uint256 public value;
    function setValue(uint256 v) external { value = v; }
    function getValue() external view returns (uint256) { return value; }
    function willRevert() external pure { revert("boom"); }
    receive() external payable {}
}

contract MulticallTest is Test {
    Multicall mc;
    Target t1;
    Target t2;

    function setUp() public {
        mc = new Multicall();
        t1 = new Target();
        t2 = new Target();
    }

    // ─── aggregate ───────────────────────────────────────────────────
    function test_aggregate_reads() public {
        t1.setValue(42);
        t2.setValue(99);

        Multicall.Call[] memory calls = new Multicall.Call[](2);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.getValue, ()));
        calls[1] = Multicall.Call(address(t2), abi.encodeCall(Target.getValue, ()));

        (, bytes[] memory results) = mc.aggregate(calls);
        assertEq(abi.decode(results[0], (uint256)), 42);
        assertEq(abi.decode(results[1], (uint256)), 99);
    }

    function test_aggregate_writes() public {
        Multicall.Call[] memory calls = new Multicall.Call[](2);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.setValue, (100)));
        calls[1] = Multicall.Call(address(t2), abi.encodeCall(Target.setValue, (200)));

        mc.aggregate(calls);
        assertEq(t1.value(), 100);
        assertEq(t2.value(), 200);
    }

    function test_aggregate_returnsBlockNumber() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.getValue, ()));
        (uint256 bn,) = mc.aggregate(calls);
        assertEq(bn, block.number);
    }

    function test_aggregate_revertsOnFailure() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.willRevert, ()));
        vm.expectRevert(bytes("call failed"));
        mc.aggregate(calls);
    }

    function test_aggregate_zeroTarget() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(0), "");
        vm.expectRevert(bytes("zero target"));
        mc.aggregate(calls);
    }

    // ─── tryAggregate ────────────────────────────────────────────────
    function test_tryAggregate_partialFailure() public {
        t1.setValue(42);
        Multicall.Call[] memory calls = new Multicall.Call[](2);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.getValue, ()));
        calls[1] = Multicall.Call(address(t1), abi.encodeCall(Target.willRevert, ()));

        Multicall.Result[] memory results = mc.tryAggregate(false, calls);
        assertTrue(results[0].success);
        assertFalse(results[1].success);
        assertEq(abi.decode(results[0].returnData, (uint256)), 42);
    }

    function test_tryAggregate_requireSuccess() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.willRevert, ()));
        vm.expectRevert(bytes("call failed"));
        mc.tryAggregate(true, calls);
    }

    function test_tryAggregate_allSuccess() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(t1), abi.encodeCall(Target.getValue, ()));
        Multicall.Result[] memory results = mc.tryAggregate(false, calls);
        assertTrue(results[0].success);
    }

    function test_tryAggregate_zeroTarget() public {
        Multicall.Call[] memory calls = new Multicall.Call[](1);
        calls[0] = Multicall.Call(address(0), "");
        vm.expectRevert(bytes("zero target"));
        mc.tryAggregate(false, calls);
    }

    // ─── aggregateWithValue ──────────────────────────────────────────
    function test_aggregateWithValue() public {
        Multicall.CallWithValue[] memory calls = new Multicall.CallWithValue[](2);
        calls[0] = Multicall.CallWithValue(address(t1), 1 ether, "");
        calls[1] = Multicall.CallWithValue(address(t2), 2 ether, "");

        mc.aggregateWithValue{value: 3 ether}(calls);
        assertEq(address(t1).balance, 1 ether);
        assertEq(address(t2).balance, 2 ether);
    }

    function test_aggregateWithValue_refundsExcess() public {
        Multicall.CallWithValue[] memory calls = new Multicall.CallWithValue[](1);
        calls[0] = Multicall.CallWithValue(address(t1), 1 ether, "");

        uint256 before = address(this).balance;
        mc.aggregateWithValue{value: 5 ether}(calls);
        assertEq(address(this).balance, before - 1 ether);
    }

    function test_aggregateWithValue_zeroTarget() public {
        Multicall.CallWithValue[] memory calls = new Multicall.CallWithValue[](1);
        calls[0] = Multicall.CallWithValue(address(0), 0, "");
        vm.expectRevert(bytes("zero target"));
        mc.aggregateWithValue(calls);
    }

    // ─── Helpers ─────────────────────────────────────────────────────
    function test_getEthBalance() public view {
        assertEq(mc.getEthBalance(address(this)), address(this).balance);
    }

    function test_getBlockNumber() public view {
        assertEq(mc.getBlockNumber(), block.number);
    }

    function test_getBlockTimestamp() public view {
        assertEq(mc.getBlockTimestamp(), block.timestamp);
    }

    receive() external payable {}
}
