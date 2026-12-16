// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ManualToken
/// @notice ERC-20 token bilkul shuru se (bina OpenZeppelin ke) likha gaya hai,
/// taake samajh aaye ke andar kya hota hai. ERC-20 sirf ek "standard" hai: functions ke naam
/// aur un ka kaam fix hai, is liye har wallet (MetaMask) aur exchange har ERC-20 token ko pehchaan leta hai.
///
/// Token asal mein sirf ek mapping hai: address → balance. "Token bhejna" = ek ka balance kam, dusre ka zyada.
contract ManualToken {
    // ===================== Token ki pehchaan =====================
    // Token ka poora naam, misaal: "Manual Token"
    string public name;
    // Chhota naam (ticker), misaal: "MAN"
    string public symbol;
    // Kitne decimals. 18 ka matlab: 1 token = 1e18 sab se chhoti units (bilkul ETH aur wei ki tarah).
    // Solidity mein decimal (float) nahi hota, is liye hum hamesha sab se chhoti unit mein hisaab rakhte hain.
    uint8 public constant decimals = 18;

    // Kul kitne tokens maujood hain (sab ke balances ka total)
    uint256 public totalSupply;

    // ===================== Asal data =====================
    // Har address ke paas kitne tokens hain
    mapping(address => uint256) public balanceOf;
    // allowance[owner][spender] = owner ne spender ko apne kitne tokens kharch karne ki ijazat di
    // (nested mapping: pehle owner, phir spender)
    mapping(address => mapping(address => uint256)) public allowance;

    // ===================== Events (standard ka hissa) =====================
    // Har transfer pe (mint pe from = address(0), burn pe to = address(0))
    event Transfer(address indexed from, address indexed to, uint256 value);
    // Har approve pe
    event Approval(address indexed owner, address indexed spender, uint256 value);

    // ===================== Custom errors =====================
    error ManualToken__InsufficientBalance(address from, uint256 balance, uint256 needed);
    error ManualToken__InsufficientAllowance(address spender, uint256 allowance, uint256 needed);
    error ManualToken__ZeroAddress();

    /// @param _name Token ka naam
    /// @param _symbol Token ka ticker
    /// @param initialSupply Shuru ke tokens (sab se chhoti unit mein, misaal 1000e18 = 1000 tokens)
    constructor(string memory _name, string memory _symbol, uint256 initialSupply) {
        name = _name;
        symbol = _symbol;
        // Saare shuru ke tokens deploy karne wale ko mil gaye ("mint")
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
        emit Transfer(address(0), msg.sender, initialSupply); // address(0) se aana = naya token bana
    }

    /// @notice Apne tokens kisi aur ko bhejo.
    /// @return true agar kamyab (standard kehta hai bool return karo)
    function transfer(address to, uint256 value) external returns (bool) {
        _transfer(msg.sender, to, value); // bhejne wala = jis ne call kiya
        return true;
    }

    /// @notice `spender` ko ijazat do ke woh tumhare `value` tokens kharch kar sake.
    /// Yeh tokens bhejta NAHI, sirf ijazat (allowance) set karta hai. Purani value overwrite ho jati hai.
    function approve(address spender, uint256 value) external returns (bool) {
        if (spender == address(0)) revert ManualToken__ZeroAddress();
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    /// @notice Spender (msg.sender) kisi aur (`from`) ke tokens `to` ko bhejta hai, ijazat ke andar rehte hue.
    /// Misaal: Uniswap tumhare tokens khud kheenchta hai jab tum ne pehle approve kiya ho.
    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 currentAllowance = allowance[from][msg.sender];
        // 1. Ijazat kaafi hai?
        if (currentAllowance < value) {
            revert ManualToken__InsufficientAllowance(msg.sender, currentAllowance, value);
        }
        // 2. Ijazat kam karo (jitna kharch hua). Upar check ho chuka, is liye unchecked mehfooz hai
        unchecked {
            allowance[from][msg.sender] = currentAllowance - value;
        }
        // 3. Asal transfer
        _transfer(from, to, value);
        return true;
    }

    /// @dev Andar ka function: balance ek se kam, dusre mein zyada. transfer aur transferFrom dono yahi use karte hain.
    function _transfer(address from, address to, uint256 value) internal {
        if (to == address(0)) revert ManualToken__ZeroAddress(); // ghalti se tokens zaya na hon
        uint256 fromBalance = balanceOf[from];
        if (fromBalance < value) revert ManualToken__InsufficientBalance(from, fromBalance, value);

        unchecked {
            balanceOf[from] = fromBalance - value; // upar check ho chuka, underflow nahi hoga
        }
        balanceOf[to] += value; // totalSupply se zyada nahi ho sakta, magar checked rakha (0.8+)
        emit Transfer(from, to, value);
    }
}
