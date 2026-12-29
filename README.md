<h1 align="center"><img src="docs/banner.svg" width="100%" alt="Open Apple Models – on-device tool calling in Swift"></h1>

<p align="center">
  <a href="https://github.com/SpaceCorps/open-apple-models/releases/latest"><strong>Download for Mac</strong></a> ·
  <a href="#add-the-swift-package">Swift package</a> ·
  <a href="docs/EXAMPLES.md">Examples</a> ·
  <a href="https://spacecorps.tech/blog/oam-tool-calling-apple-foundation-models-swift-cli-server.html">Walkthrough</a> ·
  <a href="https://spacecorps.tech/">SpaceCorps</a>
</p>

Give Apple’s on-device model a way to **call your code before it answers**. A shopkeeper can check inventory, a game engine can decide whether a gate opens, and a local chat client can receive OpenAI-style `tool_calls`. The default model runs on the device without an API key.

```text
Player    Can I afford an iron sword?
Tool      check_inventory("iron sword")  →  3 in stock, 45 gold each
Tool      read_world_state("player.gold")  →  60 gold
Smith     Aye. One sword will leave you with 15 gold.
```

## Try the CLI

On **Apple silicon with macOS 27+**, [download the CLI and check its SHA-256](https://github.com/SpaceCorps/open-apple-models/releases/latest) or build it with the macOS 27 SDK.

```sh
git clone --branch v0.1.0 --depth 1 https://github.com/SpaceCorps/open-apple-models.git
cd open-apple-models
swift build -c release --product oam
.build/release/oam available
.build/release/oam demo tavern
```

Ask Mira what’s on the menu, then order a drink. The demo shows the tool calls that look up prices and deduct gold. Live responses need Apple Intelligence turned on and the model downloaded. [Scripted tests](docs/EXAMPLES.md#testing-without-apple-intelligence) run without it.

## Add the Swift package

Use Swift tools 6.2 or newer and the version 27 SDKs. Set your minimum deployment target to **iOS, iPadOS, macOS or visionOS 27**. Add the dependency in `Package.swift`, then link the `OpenAppleModels` product to your target.

```swift
.package(url: "https://github.com/SpaceCorps/open-apple-models.git", exact: "0.1.0")
```

### Require a lookup before answering

```swift
import OpenAppleModels

let inventory = try AgentTool(
    name: "check_inventory",
    description: "Look up stock and price in gold for an item.",
    parameters: .object(["item": .string()])
) { call in
    let item = try call.string("item")
    return .json(["item": .string(item), "stock": 3, "price_gold": 45])
}

let smith = try Agent(instructions: "You run a village forge.", tools: [inventory])
let reply = try await smith.respond(
    to: "How much is an iron sword?",
    policy: ToolPolicy(choice: .required)
)
print(reply.text)
```

`.required` forces the first lookup. The next step can answer from the result. For small talk between orders, use [`.explicit`](docs/EXAMPLES.md#choosing-a-tool-mode) so the model can skip the lookup.

## Choose an integration

| Goal | Start here |
| --- | --- |
| Give an NPC memory, a personality and access to game state | [Game guide](docs/GAMES.md) · [Shopkeeper tutorial](https://spacecorps.tech/blog/on-device-npc-dialogue-apple-foundation-models-swift.html) |
| Run a local Chat Completions endpoint | [`oam serve`](docs/SERVER.md) · `http://127.0.0.1:1976/v1` |
| Let a script handle tool requests | [CLI commands and exit codes](docs/CLI.md) |
| Connect a game engine or another language | [JSON-RPC over stdio](docs/PROTOCOL.md) · [C, Python and Unity](bindings/README.md) |
| Understand how the tool loop works | [Architecture](docs/ARCHITECTURE.md) · [Measurements](docs/RESEARCH.md) |

> [!NOTE]
> Long sessions that stream tool calls can hit a Foundation Models crash. For hosts that can wait for complete replies, use `AgentConfiguration(streamsResponses: false)`. See [known limitations](docs/EXAMPLES.md#limitations-and-known-issues).

## Development

[Swift sources](src/) · [Tests](Tests/) · [Build and release guide](CONTRIBUTING.md) · [Release history](https://github.com/SpaceCorps/open-apple-models/releases)

Built by [SpaceCorps](https://spacecorps.tech/) under the [MIT license](LICENSE). Independent of Apple. Use of the model is subject to [Apple’s acceptable use requirements](https://developer.apple.com/apple-intelligence/acceptable-use-requirements-for-the-foundation-models-framework/).
