// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ManualToken} from "../src/ManualToken.sol";
import {SaylaniToken} from "../src/SaylaniToken.sol";
import {DeployTokens} from "../script/DeployTokens.s.sol";

contract ManualTokenTest is Test {
    ManualToken token;
    address deployer;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address carol = makeAddr("carol");

    uint256 constant INITIAL_SUPPLY = 1000 ether;
    uint256 constant ALICE_START = 100 ether;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function setUp() public {
        // Deploy script se deploy (script ka test bhi ho gaya)
        DeployTokens deploy = new DeployTokens();
        (token,) = deploy.run();
        deployer = msg.sender; // broadcast default sender se hua

        // Alice ko 100 tokens de do
        vm.prank(deployer);
        token.transfer(alice, ALICE_START);
    }

    // ---------------- Metadata ----------------

    function test_Metadata() public view {
        assertEq(token.name(), "Manual Token");
        assertEq(token.symbol(), "MAN");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
    }

    function test_DeployerGetsInitialSupply() public view {
        assertEq(token.balanceOf(deployer), INITIAL_SUPPLY - ALICE_START);
        assertEq(token.balanceOf(alice), ALICE_START);
    }

    function test_DeployScriptDeploysBoth() public {
        DeployTokens deploy = new DeployTokens();
        (ManualToken m, SaylaniToken s) = deploy.run();
        assertEq(m.totalSupply(), deploy.INITIAL_SUPPLY());
        assertEq(s.totalSupply(), deploy.INITIAL_SUPPLY());
        assertEq(s.owner(), msg.sender);
    }

    // ---------------- transfer ----------------

    function test_Transfer() public {
        vm.prank(alice);
        bool ok = token.transfer(bob, 30 ether);
        assertTrue(ok);
        assertEq(token.balanceOf(alice), 70 ether);
        assertEq(token.balanceOf(bob), 30 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY); // transfer se supply nahi badalti
    }

    function test_TransferEmitsEvent() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(alice, bob, 1 ether);
        vm.prank(alice);
        token.transfer(bob, 1 ether);
    }

    function test_RevertWhen_TransferMoreThanBalance() public {
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(ManualToken.ManualToken__InsufficientBalance.selector, alice, ALICE_START, 101 ether)
        );
        token.transfer(bob, 101 ether);
    }

    function test_RevertWhen_TransferToZeroAddress() public {
        vm.prank(alice);
        vm.expectRevert(ManualToken.ManualToken__ZeroAddress.selector);
        token.transfer(address(0), 1 ether);
    }

    // ---------------- approve / allowance / transferFrom ----------------

    function test_Approve() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Approval(alice, bob, 50 ether);
        vm.prank(alice);
        assertTrue(token.approve(bob, 50 ether));
        assertEq(token.allowance(alice, bob), 50 ether);
    }

    function test_ApproveOverwritesOldValue() public {
        vm.startPrank(alice);
        token.approve(bob, 50 ether);
        token.approve(bob, 10 ether); // nayi value purani ki jagah (jama nahi hoti)
        vm.stopPrank();
        assertEq(token.allowance(alice, bob), 10 ether);
    }

    function test_RevertWhen_ApproveZeroSpender() public {
        vm.prank(alice);
        vm.expectRevert(ManualToken.ManualToken__ZeroAddress.selector);
        token.approve(address(0), 1 ether);
    }

    function test_TransferFromFlowDecreasesAllowance() public {
        // 1. Alice ne Bob ko 50 ki ijazat di
        vm.prank(alice);
        token.approve(bob, 50 ether);

        // 2. Bob ne Alice ke 20 tokens Carol ko bheje
        vm.prank(bob);
        assertTrue(token.transferFrom(alice, carol, 20 ether));

        assertEq(token.balanceOf(alice), 80 ether);
        assertEq(token.balanceOf(carol), 20 ether);
        assertEq(token.balanceOf(bob), 0); // Bob ke paas khud kuch nahi aaya
        assertEq(token.allowance(alice, bob), 30 ether); // 50 - 20 = 30 bachi
    }

    function test_RevertWhen_TransferFromWithoutApproval() public {
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(ManualToken.ManualToken__InsufficientAllowance.selector, bob, 0, 1 ether)
        );
        token.transferFrom(alice, bob, 1 ether);
    }

    function test_RevertWhen_TransferFromMoreThanAllowance() public {
        vm.prank(alice);
        token.approve(bob, 5 ether);
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(ManualToken.ManualToken__InsufficientAllowance.selector, bob, 5 ether, 6 ether)
        );
        token.transferFrom(alice, bob, 6 ether);
    }

    function test_RevertWhen_TransferFromMoreThanBalance() public {
        // Ijazat zyada hai magar Alice ke paas itne tokens hi nahi
        vm.prank(alice);
        token.approve(bob, 500 ether);
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(ManualToken.ManualToken__InsufficientBalance.selector, alice, ALICE_START, 200 ether)
        );
        token.transferFrom(alice, bob, 200 ether);
    }

    // ---------------- Fuzz ----------------

    function testFuzz_Transfer(uint256 amount) public {
        amount = bound(amount, 0, ALICE_START);
        vm.prank(alice);
        token.transfer(bob, amount);
        assertEq(token.balanceOf(alice), ALICE_START - amount);
        assertEq(token.balanceOf(bob), amount);
        // Kuch bhi ho, total supply wahi rehti hai
        assertEq(token.balanceOf(alice) + token.balanceOf(bob) + token.balanceOf(deployer), INITIAL_SUPPLY);
    }

    function testFuzz_TransferFrom(uint256 approved, uint256 spent) public {
        approved = bound(approved, 0, ALICE_START);
        spent = bound(spent, 0, approved);
        vm.prank(alice);
        token.approve(bob, approved);
        vm.prank(bob);
        token.transferFrom(alice, carol, spent);
        assertEq(token.allowance(alice, bob), approved - spent);
        assertEq(token.balanceOf(carol), spent);
    }
}
