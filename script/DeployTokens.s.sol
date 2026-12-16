// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ManualToken} from "../src/ManualToken.sol";
import {SaylaniToken} from "../src/SaylaniToken.sol";

/// @title DeployTokens
/// @notice Dono tokens deploy karta hai, har ek ki 1000 tokens initial supply deployer ko.
contract DeployTokens is Script {
    uint256 public constant INITIAL_SUPPLY = 1000 ether; // 1000 tokens (18 decimals) — "ether" sirf 1e18 ka shortcut hai

    function run() external returns (ManualToken manualToken, SaylaniToken saylaniToken) {
        vm.startBroadcast();
        manualToken = new ManualToken("Manual Token", "MAN", INITIAL_SUPPLY);
        saylaniToken = new SaylaniToken(INITIAL_SUPPLY);
        vm.stopBroadcast();

        console.log("ManualToken deployed at:", address(manualToken));
        console.log("SaylaniToken deployed at:", address(saylaniToken));
    }
}
