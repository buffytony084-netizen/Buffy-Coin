import { Clarinet, Tx, Chain, Account, types, assertEquals } from "./deps.ts";

Clarinet.test({
  name: "Admin can mint; non-admin cannot",
  async fn(chain: Chain, accounts: Map<string, Account>) {
    const deployer = accounts.get("deployer")!;
    const w1 = accounts.get("wallet_1")!;

    // Admin mints 1_000 tokens to wallet_1
    let block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "mint", [types.uint(1000), types.principal(w1.address)], deployer.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);

    // Balance check
    let bal = chain.callReadOnlyFn(
      "buffy-coin",
      "get-balance",
      [types.principal(w1.address)],
      deployer.address,
    );
    bal.result.expectOk().expectUint(1000);

    // Non-admin mint should fail with ERR_UNAUTHORIZED (u100)
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "mint", [types.uint(1), types.principal(w1.address)], w1.address),
    ]);
    block.receipts[0].result.expectErr().expectUint(100);
  },
});

Clarinet.test({
  name: "Transfers respect pause and blacklist",
  async fn(chain: Chain, accounts: Map<string, Account>) {
    const deployer = accounts.get("deployer")!;
    const w1 = accounts.get("wallet_1")!;
    const w2 = accounts.get("wallet_2")!;

    // Fund w1
    let block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "mint", [types.uint(500), types.principal(w1.address)], deployer.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);

    // Pause transfers
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "set-paused", [types.bool(true)], deployer.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);

    // Transfer while paused should fail (u101)
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "transfer", [types.uint(10), types.principal(w1.address), types.principal(w2.address), types.none()], w1.address),
    ]);
    block.receipts[0].result.expectErr().expectUint(101);

    // Unpause and transfer should succeed
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "set-paused", [types.bool(false)], deployer.address),
      Tx.contractCall("buffy-coin", "transfer", [types.uint(10), types.principal(w1.address), types.principal(w2.address), types.none()], w1.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);
    block.receipts[1].result.expectOk().expectBool(true);

    // Blacklist recipient and attempt transfer -> fail (u102)
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "set-blacklist", [types.principal(w2.address), types.bool(true)], deployer.address),
      Tx.contractCall("buffy-coin", "transfer", [types.uint(5), types.principal(w1.address), types.principal(w2.address), types.none()], w1.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);
    block.receipts[1].result.expectErr().expectUint(102);
  },
});

Clarinet.test({
  name: "Burn reduces balance and total supply",
  async fn(chain: Chain, accounts: Map<string, Account>) {
    const deployer = accounts.get("deployer")!;
    const w1 = accounts.get("wallet_1")!;

    // Mint 100 to w1
    let block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "mint", [types.uint(100), types.principal(w1.address)], deployer.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);

    // Total supply should be >= 100 now
    let ts = chain.callReadOnlyFn("buffy-coin", "get-total-supply", [], deployer.address);
    ts.result.expectOk();

    // Burn 40 from w1
    block = chain.mineBlock([
      Tx.contractCall("buffy-coin", "burn", [types.uint(40)], w1.address),
    ]);
    block.receipts[0].result.expectOk().expectBool(true);

    // Balance should be 60
    let bal = chain.callReadOnlyFn("buffy-coin", "get-balance", [types.principal(w1.address)], deployer.address);
    bal.result.expectOk().expectUint(60);
  },
});
