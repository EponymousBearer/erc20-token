// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

// OpenZeppelin: audited (jaancha parkha) library. ERC-20 ka saara code (transfer, approve, ...) is mein pehle se hai.
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title SaylaniToken (SAY)
/// @notice OpenZeppelin ka ERC20 + Ownable. Hum ne sirf mint (sirf owner) aur burn khud likha.
contract SaylaniToken is ERC20, Ownable {
    /// @param initialSupply Shuru ke tokens (wei units mein) jo deployer ko milenge
    // ERC20("Saylani Token", "SAY") = parent constructor ko naam aur symbol diya
    // Ownable(msg.sender) = deploy karne wala owner bana
    constructor(uint256 initialSupply) ERC20("Saylani Token", "SAY") Ownable(msg.sender) {
        _mint(msg.sender, initialSupply); // _mint = OpenZeppelin ka internal function, totalSupply bhi barhata hai
    }

    /// @notice Naye tokens banao. Sirf owner (onlyOwner modifier OpenZeppelin ke Ownable se aaya).
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount); // to ka balance + amount, totalSupply + amount, Transfer(address(0), to, amount)
    }

    /// @notice Apne tokens jala do (hamesha ke liye khatam). Koi bhi sirf APNE tokens jala sakta hai.
    function burn(uint256 amount) external {
        _burn(msg.sender, amount); // balance - amount, totalSupply - amount, Transfer(msg.sender, address(0), amount)
    }
}
