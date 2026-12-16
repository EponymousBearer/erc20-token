# Notes 05: ERC-20 Token

> Practical project: `05-erc20-token/src/ManualToken.sol` (shuru se likha) + `src/SaylaniToken.sol` (OpenZeppelin)
> Tests: `forge test` (28 tests, 4 fuzz). Code walkthrough isi file ke aakhir mein hai.

**ERC-20** Ethereum pe **fungible token** banane ka **standard** hai. Standard ka matlab: functions ke naam, parameters aur events **fix** hain. Is liye MetaMask, Uniswap, Binance waghera **har** ERC-20 token ko bina kisi extra code ke samajh lete hain. USDT, USDC, LINK, UNI sab ERC-20 hain.

---

## 1. Misaal (analogy)

**Token = bank ka register.** Bank mein asal mein koi "note" idhar udhar nahi jata. Bas register mein likha hota hai:

| Account | Balance |
|---|---|
| Ali | 100 |
| Sara | 50 |

Ali ne Sara ko 30 bheje = register mein **Ali - 30, Sara + 30**. Bas! ERC-20 contract bhi yahi hai: ek `mapping(address => uint256) balanceOf`.

**Approve / transferFrom = cheque book.** Ali ne bijli company ko likh kar diya: "tum mere account se **zyada se zyada 50** nikal sakti ho" (`approve`). Ab company khud jab chahe Ali ke account se paisa nikalti hai (`transferFrom`), aur har dafa limit kam hoti jati hai.

---

## 2. Fungible vs Non-fungible ⭐

| | Fungible (ERC-20) | Non-fungible (ERC-721) |
|---|---|---|
| Matlab | Har unit bilkul ek jaisi, badli ja sakti hai | Har unit anokhi (unique) |
| Misaal | 100 rupay ka ek note = 100 rupay ka dusra note | Plot ki registry, painting, cricket ticket (seat number) |
| Contract mein | `address → amount` | `tokenId → owner` |
| Next assignment | | Assignment 6 |

---

## 3. ERC-20 standard: 6 functions + 2 events ⭐⭐

| Function | Kaam | State badalta hai? |
|---|---|---|
| `totalSupply()` | Kul kitne tokens hain | ❌ view |
| `balanceOf(addr)` | Kisi ke paas kitne | ❌ view |
| `transfer(to, amount)` | Apne tokens bhejo | ✅ |
| `approve(spender, amount)` | Kisi ko ijazat do ke tumhare tokens kharch kare | ✅ |
| `allowance(owner, spender)` | Kitni ijazat baqi hai | ❌ view |
| `transferFrom(from, to, amount)` | Ijazat ke sath kisi aur ke tokens bhejo | ✅ |

| Event | Kab |
|---|---|
| `Transfer(from, to, value)` | Har transfer, mint (`from = address(0)`), burn (`to = address(0)`) |
| `Approval(owner, spender, value)` | Har approve |

**Optional (magar sab rakhte hain):** `name()`, `symbol()`, `decimals()`.

---

## 4. decimals = 18 ka matlab ⭐

Solidity mein decimal (float) nahi hota. Is liye token ko **sab se chhoti unit** mein store karte hain, bilkul ETH aur wei ki tarah.

| Dikhne mein | Contract mein (18 decimals) |
|---|---|
| 1 MAN | `1_000000000000000000` = `1e18` |
| 0.5 MAN | `5e17` |
| 1000 MAN | `1000e18` = `1000 ether` |

- `1000 ether` sirf `1000 * 1e18` ka shortcut hai. Is ka ETH se koi lena dena nahi.
- `decimals` sirf **dikhane** ke liye hai (wallet ko batata hai ke kahan point lagana hai). Contract hamesha integers mein hisaab karta hai.
- USDC/USDT **6 decimals** use karte hain. Har token ka `decimals()` check karna zaroori hai.

---

## 5. approve + transferFrom flow kyun? ⭐⭐

**Masla:** Ek contract (misaal Uniswap) ko **pata nahi chalta** ke tum ne use tokens bheje. ERC-20 `transfer` contract ka koi function call nahi karta, sirf mapping update hoti hai. Is liye Uniswap ko "tokens aa gaye, ab swap karo" ka signal nahi milta.

**Hal (2 steps):**
```
Step 1:  Ali → token.approve(Uniswap, 50)        // "Uniswap, tum mere 50 tak le sakte ho"
Step 2:  Ali → Uniswap.swap(...)
              └─ Uniswap → token.transferFrom(Ali, Uniswap, 50)   // Uniswap khud kheenchta hai
```
Uniswap khud tokens kheenchta hai, is liye use pakka pata hai ke tokens aa gaye aur woh usi transaction mein swap kar deta hai.

| Step | Kaun call karta hai | `msg.sender` |
|---|---|---|
| `approve(spender, x)` | Token ka maalik (Ali) | Ali |
| `transferFrom(Ali, to, x)` | Spender (Uniswap / Bob) | Spender |

⚠️ `approve` tokens **bhejta nahi**, sirf ijazat ka record banata hai.
⚠️ `approve` purani value **overwrite** karta hai, jama nahi karta (50 phir 10 = 10).
⚠️ **Infinite approval** (`type(uint256).max`) khatarnak hai: agar woh contract hack ho gaya to tumhare saare tokens ja sakte hain.

---

## 6. Mint aur Burn

| | Kya hota hai | totalSupply | Event |
|---|---|---|---|
| **Mint** | Naye tokens bante hain | ⬆️ barhti hai | `Transfer(address(0), to, amount)` |
| **Burn** | Tokens hamesha ke liye khatam | ⬇️ ghat'ti hai | `Transfer(from, address(0), amount)` |
| **Transfer** | Ek se dusre ke paas | Same | `Transfer(from, to, amount)` |

- `SaylaniToken.mint` sirf **owner** kar sakta hai (`onlyOwner`), warna koi bhi apne liye tokens bana leta.
- `burn` koi bhi kar sakta hai, magar sirf **apne** tokens (`_burn(msg.sender, ...)`).

---

## 7. Khud likha vs OpenZeppelin ⭐

| | ManualToken | SaylaniToken (OpenZeppelin) |
|---|---|---|
| Code | Har line khud likhi | `is ERC20, Ownable`, sirf mint/burn likha |
| Faida | Andar ka kaam samajh aata hai | **Audited** (security experts ne jaancha), battle-tested |
| Khatra | Bug reh sakta hai | Kam |
| Asal project mein | Sirf seekhne ke liye | ✅ Yahi use karo |

**OpenZeppelin** = audited smart contract library. Install: `forge install OpenZeppelin/openzeppelin-contracts`. Phir `foundry.toml` mein **remapping**:
```toml
remappings = ["@openzeppelin/contracts/=lib/openzeppelin-contracts/contracts/"]
```
Is se `import "@openzeppelin/contracts/..."` sahi folder pe point karta hai.

OpenZeppelin mein `_mint`, `_burn`, `_transfer` **internal** functions hain (`_` se shuru). Hum unhe apne public functions (`mint`, `burn`) ke andar se call karte hain aur apni shartein (onlyOwner) lagate hain.

---

## 8. Tests ka khulasa

| Test | Kya prove karta hai |
|---|---|
| `test_Metadata` | name, symbol, decimals 18, totalSupply sahi |
| `test_Transfer` | Bhejne wale ka balance kam, lene wale ka zyada, supply same |
| `test_RevertWhen_TransferMoreThanBalance` | `InsufficientBalance(alice, 100e18, 101e18)` |
| `test_RevertWhen_TransferToZeroAddress` | address(0) ko bhejna mana |
| `test_ApproveOverwritesOldValue` | 50 phir 10 approve → allowance 10 |
| `test_TransferFromFlowDecreasesAllowance` ⭐ | Approve 50, transferFrom 20 → allowance 30, Bob ke paas khud kuch nahi |
| `test_RevertWhen_TransferFromWithoutApproval` | Bina ijazat `InsufficientAllowance` |
| `test_RevertWhen_TransferFromMoreThanBalance` | Ijazat zyada ho magar balance kam ho to bhi revert |
| `test_OwnerCanMint` / `test_RevertWhen_NonOwnerMints` | Sirf owner mint, warna `OwnableUnauthorizedAccount` |
| `test_Burn` / `test_RevertWhen_BurnMoreThanBalance` | Burn se supply kam, zyada burn → revert |
| `testFuzz_Transfer` | Random amount: kuch bhi ho, sab balances ka total = totalSupply |
| `testFuzz_TransferFrom` | Random approve/spend: allowance = approved - spent |
| `testFuzz_MintThenBurn` | Random mint/burn: supply ka hisaab hamesha sahi |

---

## 9. Code walkthrough: ManualToken.sol

### Part 1: Pehchaan aur data
```solidity
string public name;
string public symbol;
uint8 public constant decimals = 18;
uint256 public totalSupply;
mapping(address => uint256) public balanceOf;
mapping(address => mapping(address => uint256)) public allowance;
```
- `public` variables ka getter compiler khud banata hai. Is liye `balanceOf(addr)` aur `allowance(owner, spender)` functions **khud ban gaye**. Standard ke functions alag se likhne ki zaroorat nahi pari.
- `allowance[owner][spender]`: **nested mapping**. Pehli key maalik, dusri key spender.

### Part 2: Constructor (pehla mint)
```solidity
constructor(string memory _name, string memory _symbol, uint256 initialSupply) {
    name = _name;
    symbol = _symbol;
    totalSupply = initialSupply;
    balanceOf[msg.sender] = initialSupply;
    emit Transfer(address(0), msg.sender, initialSupply);
}
```
- Saare shuru ke tokens deploy karne wale ko.
- `Transfer(address(0), ...)`: standard kehta hai mint ko aise hi log karo. Etherscan isi se "minted" dikhata hai.

### Part 3: transfer()
```solidity
function transfer(address to, uint256 value) external returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
}
```
- `msg.sender` hi bhejne wala hai, is liye koi kisi aur ke tokens `transfer` se nahi bhej sakta.
- `return true`: standard yahi maangta hai.

### Part 4: approve()
```solidity
function approve(address spender, uint256 value) external returns (bool) {
    if (spender == address(0)) revert ManualToken__ZeroAddress();
    allowance[msg.sender][spender] = value;
    emit Approval(msg.sender, spender, value);
    return true;
}
```
- Sirf ek number likha. Koi token hila nahi.

### Part 5: transferFrom() ⭐
```solidity
function transferFrom(address from, address to, uint256 value) external returns (bool) {
    uint256 currentAllowance = allowance[from][msg.sender];
    if (currentAllowance < value) {
        revert ManualToken__InsufficientAllowance(msg.sender, currentAllowance, value);
    }
    unchecked { allowance[from][msg.sender] = currentAllowance - value; }
    _transfer(from, to, value);
    return true;
}
```
- `allowance[from][msg.sender]`: **from** ne **msg.sender (spender)** ko kitni ijazat di.
- Pehle check, phir ijazat kam, phir asal transfer.
- `unchecked`: 0.8+ mein har minus pe overflow check hota hai (gas lagti hai). Hum ne upar khud check kar liya ke `currentAllowance >= value`, is liye underflow ho hi nahi sakta. To check band kar ke gas bachai.

### Part 6: _transfer() (andar ka engine)
```solidity
function _transfer(address from, address to, uint256 value) internal {
    if (to == address(0)) revert ManualToken__ZeroAddress();
    uint256 fromBalance = balanceOf[from];
    if (fromBalance < value) revert ManualToken__InsufficientBalance(from, fromBalance, value);
    unchecked { balanceOf[from] = fromBalance - value; }
    balanceOf[to] += value;
    emit Transfer(from, to, value);
}
```
- `internal` + `_` naam: sirf contract ke andar se. `transfer` aur `transferFrom` dono isi ko use karte hain (code dobara nahi likha).
- `to == address(0)` check: ghalti se tokens "black hole" mein na chale jayen.

---

## 10. Code walkthrough: SaylaniToken.sol

```solidity
contract SaylaniToken is ERC20, Ownable {
    constructor(uint256 initialSupply) ERC20("Saylani Token", "SAY") Ownable(msg.sender) {
        _mint(msg.sender, initialSupply);
    }
    function mint(address to, uint256 amount) external onlyOwner { _mint(to, amount); }
    function burn(uint256 amount) external { _burn(msg.sender, amount); }
}
```
- `is ERC20, Ownable`: **multiple inheritance**. ERC-20 ke saare functions aur `owner` / `onlyOwner` mil gaye.
- `ERC20("Saylani Token", "SAY")`: parent ke constructor ko arguments diye.
- `Ownable(msg.sender)`: OpenZeppelin v5 mein owner batana **zaroori** hai (v4 mein khud ho jata tha).
- `_mint` / `_burn` OpenZeppelin ke internal functions hain. Yeh balance, totalSupply dono update karte hain aur `Transfer` event bhi khud emit karte hain.
- OpenZeppelin ke errors: `ERC20InsufficientBalance`, `ERC20InsufficientAllowance` (`IERC20Errors` mein), `OwnableUnauthorizedAccount`.

---

## 11. Aam ghaltiyan

| Ghalti | Sahi |
|---|---|
| "approve se tokens chale jate hain" | Nahi. approve sirf ijazat ka record hai |
| transferFrom mein allowance kam na karna | Phir spender baar baar wahi ijazat use kar leta |
| `allowance[msg.sender][from]` (ulta) | `allowance[from][msg.sender]`: pehle maalik, phir spender |
| 1 token = `1` likhna | 18 decimals: 1 token = `1e18` |
| Har token ke 18 decimals samajhna | USDC/USDT ke 6 hain. `decimals()` check karo |
| `mint` pe `onlyOwner` bhool jana | Koi bhi apne liye unlimited tokens bana lega |
| Mint/burn pe Transfer event na dena | Wallet/Etherscan ko pata nahi chalega |
| Asal project mein apna ERC-20 likhna | OpenZeppelin use karo (audited) |
| Contract ko `transfer` se tokens bhej kar samajhna ke contract ko pata chal gaya | Contract ko pata nahi chalta. approve + transferFrom pattern use karo |

---

## 12. Ek line mein yaad karo
- **ERC-20** = fungible token ka standard. Token = `address → balance` mapping
- **6 functions:** totalSupply, balanceOf, transfer, approve, allowance, transferFrom. **2 events:** Transfer, Approval
- **decimals 18** = 1 token = 1e18 units. Sirf dikhane ke liye
- **approve** = ijazat (token nahi hilta). **transferFrom** = spender kheenchta hai, allowance kam hoti hai
- `allowance[maalik][spender]`
- **Mint** = `Transfer(address(0), to)`, supply ⬆️. **Burn** = `Transfer(from, address(0))`, supply ⬇️
- **OpenZeppelin** = audited library. `_mint`, `_burn` internal hain, apni shart laga kar public banao
- **unchecked** sirf tab jab pehle khud check kar liya ho
