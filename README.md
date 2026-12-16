# Assignment 5: ERC-20 Token

**Course:** Saylani Mass IT Training. Blockchain & Smart Contract Development
**Topic:** Fungible tokens and the ERC-20 standard
**Tooling:** Solidity 0.8.24 · Foundry · OpenZeppelin Contracts v5

An **ERC-20 token** is a *fungible* token: every unit is identical and interchangeable (like rupees or USDT).
ERC-20 is a **standard interface**: fixed function names and events (`transfer`, `approve`,
`transferFrom`, `balanceOf`, `allowance`, `Transfer`, `Approval`, ...). Because every token follows the
same interface, wallets, exchanges and DeFi protocols can work with any ERC-20 without custom code.

This project contains two tokens:

1. **`ManualToken` (MAN)**: a minimal ERC-20 written **from scratch**, heavily commented, so the internals
   (balances mapping, nested allowance mapping, events, revert checks) are visible.
2. **`SaylaniToken` (SAY)**: the production way, built on **OpenZeppelin `ERC20` + `Ownable`**, adding
   `mint` (owner only) and `burn`.

- 📘 Full theory notes and a line-by-line code walkthrough (Roman Urdu): [NOTES.md](NOTES.md)


<!-- sepolia-deployment:start -->

## Sepolia Testnet Deployment (verified on Etherscan)

Deployed with Foundry (`forge script ... --broadcast --verify`) by `0xE4A1B4F4b145eaaE81AAf90211e35A60c1A1d7D4`. Chain ID 11155111.

| Script | Contract | Address (verified source) | Tx |
|---|---|---|---|
| `DeployTokens.s.sol` | ManualToken | [`0xeb935967e92a157ae37afe0758830279eec5c3d7`](https://sepolia.etherscan.io/address/0xeb935967e92a157ae37afe0758830279eec5c3d7#code) | [`0x73e9299f…`](https://sepolia.etherscan.io/tx/0x73e9299fa29ee53616ec659eeb5e77e08b8fd9688fcd948baaac105567367182) |
| `DeployTokens.s.sol` | SaylaniToken | [`0xcf081a968ea12dad1e284736de41f9357f3790d5`](https://sepolia.etherscan.io/address/0xcf081a968ea12dad1e284736de41f9357f3790d5#code) | [`0x237d09c6…`](https://sepolia.etherscan.io/tx/0x237d09c6bf9676d2b587c7b404396ac258fc376bcf433573ddc62e0f91b46f01) |

<!-- sepolia-deployment:end -->

---

## 1. Project structure

```
05-erc20-token/
├── src/
│   ├── ManualToken.sol            ERC-20 from scratch (no imports)
│   └── SaylaniToken.sol           OpenZeppelin ERC20 + Ownable, mint / burn
├── script/DeployTokens.s.sol      Deploys both tokens (1000 tokens initial supply each)
├── test/
│   ├── ManualToken.t.sol          16 tests (incl. 2 fuzz tests, deploy script test)
│   └── SaylaniToken.t.sol         12 tests (incl. 2 fuzz tests)
├── lib/openzeppelin-contracts     OpenZeppelin (git submodule)
└── NOTES.md                       Theory and walkthrough
```

## 2. How to run

```bash
git clone --recursive <this-repo>
cd 05-erc20-token
forge build
forge test -vv

# local deployment
anvil
forge script script/DeployTokens.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --private-key <anvil-private-key>
```

If you cloned without `--recursive`, run `forge install` (or `git submodule update --init --recursive`).
The remapping `@openzeppelin/contracts/=lib/openzeppelin-contracts/contracts/` is set in `foundry.toml`.

## 3. Contract functions

### ManualToken (from scratch)

| Function / item | Description |
|---|---|
| `name`, `symbol` | Token name and ticker, set in the constructor |
| `decimals` | `18` (constant). 1 token = 10¹⁸ smallest units |
| `totalSupply` | Total tokens in existence (minted to the deployer in the constructor) |
| `balanceOf(addr)` | Public mapping: tokens held by an address |
| `allowance(owner, spender)` | Public nested mapping: how much `spender` may spend from `owner` |
| `transfer(to, value)` | Move the caller's tokens to `to` |
| `approve(spender, value)` | Allow `spender` to spend up to `value` of the caller's tokens (overwrites) |
| `transferFrom(from, to, value)` | Spender moves `from`'s tokens; allowance is decreased by `value` |
| `Transfer`, `Approval` | Standard events |
| Errors | `ManualToken__InsufficientBalance`, `ManualToken__InsufficientAllowance`, `ManualToken__ZeroAddress` |

### SaylaniToken (OpenZeppelin)

| Function | Who | Description |
|---|---|---|
| All ERC-20 functions | anyone | Inherited from OpenZeppelin `ERC20` |
| `mint(to, amount)` | owner | Creates new tokens (`totalSupply` increases) |
| `burn(amount)` | any holder | Destroys the caller's own tokens (`totalSupply` decreases) |
| `owner()`, `transferOwnership`, `renounceOwnership` | owner | Inherited from `Ownable` |

## 4. Concepts → where in code

| Concept | In the code |
|---|---|
| **Fungible token = balances mapping** | `mapping(address => uint256) public balanceOf` |
| **Allowance (nested mapping)** | `mapping(address => mapping(address => uint256)) public allowance` |
| **approve → transferFrom flow** | `ManualToken.approve` / `ManualToken.transferFrom` |
| **Allowance decreases on spend** | `allowance[from][msg.sender] = currentAllowance - value` |
| **decimals (18)** | `uint8 public constant decimals = 18`; amounts like `1000 ether` = 1000 tokens |
| **Mint = Transfer from address(0)** | `ManualToken` constructor, `SaylaniToken.mint` → `_mint` |
| **Burn = Transfer to address(0)** | `SaylaniToken.burn` → `_burn` |
| **Events** | `Transfer`, `Approval` |
| **Custom errors** | `ManualToken__*`, OpenZeppelin `ERC20InsufficientBalance`, `ERC20InsufficientAllowance` |
| **`unchecked` after an explicit check** | `_transfer`, `transferFrom` in `ManualToken` |
| **Inheritance + parent constructors** | `SaylaniToken is ERC20, Ownable` with `ERC20("Saylani Token", "SAY") Ownable(msg.sender)` |
| **Access control** | `onlyOwner` on `mint` |
| **Fuzz testing** | `testFuzz_Transfer`, `testFuzz_TransferFrom`, `testFuzz_MintThenBurn` |
| **Deploy script tested** | Both test suites deploy through `DeployTokens.run()` |

## 5. Test results

```
$ forge test
Ran 16 tests for test/ManualToken.t.sol:ManualTokenTest
[PASS] testFuzz_Transfer(uint256) (runs: 256, μ: 112209, ~: 113041)
[PASS] testFuzz_TransferFrom(uint256,uint256) (runs: 256, μ: 137016, ~: 139413)
[PASS] test_Approve() (gas: 67929)
[PASS] test_ApproveOverwritesOldValue() (gas: 95670)
[PASS] test_DeployScriptDeploysBoth() (gas: 4950127)
[PASS] test_DeployerGetsInitialSupply() (gas: 21178)
[PASS] test_Metadata() (gas: 39703)
[PASS] test_RevertWhen_ApproveZeroSpender() (gas: 33587)
[PASS] test_RevertWhen_TransferFromMoreThanAllowance() (gas: 89684)
[PASS] test_RevertWhen_TransferFromMoreThanBalance() (gas: 94929)
[PASS] test_RevertWhen_TransferFromWithoutApproval() (gas: 41004)
[PASS] test_RevertWhen_TransferMoreThanBalance() (gas: 40013)
[PASS] test_RevertWhen_TransferToZeroAddress() (gas: 33653)
[PASS] test_Transfer() (gas: 87340)
[PASS] test_TransferEmitsEvent() (gas: 68766)
[PASS] test_TransferFromFlowDecreasesAllowance() (gas: 159957)
Suite result: ok. 16 passed; 0 failed; 0 skipped; finished in 32.19ms (49.66ms CPU time)

Ran 12 tests for test/SaylaniToken.t.sol:SaylaniTokenTest
[PASS] testFuzz_MintThenBurn(uint128,uint128) (runs: 256, μ: 115303, ~: 115877)
[PASS] testFuzz_Transfer(uint256) (runs: 256, μ: 80667, ~: 80180)
[PASS] test_ApproveAndTransferFrom() (gas: 139647)
[PASS] test_Burn() (gas: 56817)
[PASS] test_Metadata() (gas: 50238)
[PASS] test_OwnerCanMint() (gas: 79019)
[PASS] test_OwnerIsDeployer() (gas: 2391)
[PASS] test_RevertWhen_BurnMoreThanBalance() (gas: 37149)
[PASS] test_RevertWhen_InsufficientAllowance() (gas: 92031)
[PASS] test_RevertWhen_InsufficientBalance() (gas: 40225)
[PASS] test_RevertWhen_NonOwnerMints() (gas: 37108)
[PASS] test_Transfer() (gas: 69225)
Suite result: ok. 12 passed; 0 failed; 0 skipped; finished in 32.12ms (53.46ms CPU time)

Ran 2 test suites in 34.65ms (64.30ms CPU time): 28 tests passed, 0 failed, 0 skipped (28 total tests)
```
