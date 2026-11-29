// Prints the nixpkgs rev eklipsetech/toolchain locks; the fork pins exactly that, so CI and the clans build one drv.
const server = process.env.GITHUB_SERVER_URL.replace(/\/$/, "");
const res = await fetch(`${server}/api/v1/repos/eklipsetech/toolchain/raw/flake.lock?ref=main`, {
  headers: { Authorization: `token ${process.env.CI_BOT_TOKEN}` },
});
if (!res.ok) throw new Error(`toolchain flake.lock: HTTP ${res.status}`);
const lock = await res.json();
const node = lock.nodes[lock.nodes[lock.root].inputs.nixpkgs];
if (node.locked.type !== "github" || node.locked.owner !== "NixOS" || node.locked.repo !== "nixpkgs")
  throw new Error(`toolchain's nixpkgs is not github:NixOS/nixpkgs: ${JSON.stringify(node.locked)}`);
console.log(node.locked.rev);
