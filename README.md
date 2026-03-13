MemeNet is a decentralized marketplace for verified digital memes built on the Stacks blockchain using Clarity smart contracts. It enables creators to mint, list, and trade digital memes as unique digital assets with verified ownership and provenance tracking.

## Features

### Core Functionality
- **Meme Minting**: Create unique digital meme assets with metadata
- **Marketplace Trading**: Buy and sell memes with STX tokens
- **Ownership Verification**: Transparent ownership records on blockchain
- **Price Discovery**: Dynamic pricing through marketplace mechanics
- **Creator Royalties**: Original creators earn from secondary sales
- **Meme Collections**: Organize memes by categories and themes

### Smart Contract Features
- Decentralized ownership management
- Automated royalty distribution
- Price validation and escrow
- Meme metadata storage
- Trading history tracking
- Creator verification system

## Architecture

### Contract Structure
```
contracts/
├── memenet-marketplace.clar    # Main marketplace contract
```

### Data Models
- **Memes**: Unique digital assets with metadata and ownership
- **Listings**: Active marketplace offers with pricing
- **Users**: Creator profiles and trading statistics
- **Transactions**: Complete trading history

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing
- Node.js for development tools

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd memenet

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development
```bash
# Create new contract
clarinet contract new <contract-name>

# Check all contracts
clarinet check

# Start local blockchain
clarinet integrate
```

## Contract Functions

### Public Functions
- `mint-meme`: Create a new meme NFT
- `list-meme`: List meme for sale in marketplace
- `buy-meme`: Purchase a listed meme
- `update-listing`: Modify listing price
- `cancel-listing`: Remove meme from marketplace
- `transfer-meme`: Transfer meme ownership

### Read-Only Functions
- `get-meme-info`: Retrieve meme metadata
- `get-listing-info`: Get marketplace listing details
- `get-owner`: Check meme ownership
- `get-user-memes`: List user's memes
- `get-marketplace-stats`: Trading statistics

## Usage Examples

### Minting a Meme
```clarity
(mint-meme "Doge Classic" "https://example.com/doge.jpg" "The original doge meme")
```

### Listing for Sale
```clarity
(list-meme u1 u1000000) ;; List meme #1 for 1 STX
```

### Buying a Meme
```clarity
(buy-meme u1) ;; Buy meme #1
```

## Testing

Run the comprehensive test suite:
```bash
clarinet test
```

Test coverage includes:
- Meme minting functionality
- Marketplace operations
- Ownership transfers
- Error handling
- Edge cases

## Deployment

### Local Deployment
```bash
clarinet integrate
```

### Testnet Deployment
1. Configure `settings/Testnet.toml`
2. Deploy using Clarinet or Stacks CLI
3. Verify contract deployment

### Mainnet Deployment
1. Audit contract code thoroughly
2. Configure `settings/Mainnet.toml`
3. Deploy with proper security measures

## Security Considerations

- All STX transfers use secure native functions
- Ownership verification on every operation
- Input validation for all public functions
- Protection against reentrancy attacks
- Proper error handling and validation

## Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

- Project Link: [https://github.com/your-username/memenet](https://github.com/your-username/memenet)
- Documentation: [https://docs.memenet.xyz](https://docs.memenet.xyz)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language development team
- Open source meme culture community

---

**Built with ❤️ for the decentralized meme economy**