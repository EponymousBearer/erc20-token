// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {SaylaniToken} from "../src/SaylaniToken.sol";
import {DeployTokens} from "../script/DeployTokens.s.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

contract SaylaniTokenTest is Test {
    SaylaniToken token;
    address owner;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    uint256 constant INITIAL_SUPPLY = 1000 ether;

    function setUp() public {
        DeployTokens deploy = new DeployTokens();
        (, token) = deploy.run();
        owner = token.owner();
    }

    function test_Metadata() public view {
        assertEq(token.name(), "Saylani Token");
        assertEq(token.symbol(), "SAY");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }

    function test_OwnerIsDeployer() public view {
        assertEq(owner, msg.sender);
    }

    // ---------------- transfer / approve (OpenZeppelin se aaye) ----------------

    function test_Transfer() public {
        vm.prank(owner);
        token.transfer(alice, 10 ether);
        assertEq(token.balanceOf(alice), 10 ether);
    }

    function test_RevertWhen_InsufficientBalance() public {
        vm.prank(alice); // alice ke paas 0 tokens
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InsufficientBalance.selector, alice, 0, 1 ether));
        token.transfer(bob, 1 ether);
    }

    function test_ApproveAndTransferFrom() public {
        vm.prank(owner);
        token.approve(alice, 40 ether);
        vm.prank(alice);
        token.transferFrom(owner, bob, 15 ether);
        assertEq(token.balanceOf(bob), 15 ether);
        assertEq(token.allowance(owner, alice), 25 ether); // allowance kam hui
    }

    function test_RevertWhen_InsufficientAllowance() public {
        vm.prank(owner);
        token.approve(alice, 1 ether);
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, alice, 1 ether, 2 ether)
        );
        token.transferFrom(owner, bob, 2 ether);
    }

    // ---------------- mint ----------------

    function test_OwnerCanMint() public {
        vm.prank(owner);
        token.mint(alice, 50 ether);
        assertEq(token.balanceOf(alice), 50 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY + 50 ether); // supply barhi
    }

    function test_RevertWhen_NonOwnerMints() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        token.mint(alice, 50 ether);
    }

    // ---------------- burn ----------------

    function test_Burn() public {
        vm.prank(owner);
        token.burn(100 ether);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - 100 ether);
        assertEq(token.totalSupply(), INITIAL_SUPPLY - 100 ether); // supply ghati
    }

    function test_RevertWhen_BurnMoreThanBalance() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InsufficientBalance.selector, alice, 0, 1 ether));
        token.burn(1 ether);
    }

    // ---------------- Fuzz ----------------

    function testFuzz_MintThenBurn(uint128 mintAmount, uint128 burnAmount) public {
        vm.assume(burnAmount <= mintAmount);
        vm.prank(owner);
        token.mint(alice, mintAmount);
        vm.prank(alice);
        token.burn(burnAmount);
        assertEq(token.balanceOf(alice), uint256(mintAmount) - burnAmount);
        assertEq(token.totalSupply(), INITIAL_SUPPLY + mintAmount - burnAmount);
    }

    function testFuzz_Transfer(uint256 amount) public {
        amount = bound(amount, 0, INITIAL_SUPPLY);
        vm.prank(owner);
        token.transfer(alice, amount);
        assertEq(token.balanceOf(alice), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
    }
}
