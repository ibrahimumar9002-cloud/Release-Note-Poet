# Release-Note-Poet

> Turns 'fixed stuff' into luminous prose.

## Overview

Release-Note-Poet is a smart contract system built on the Stacks blockchain that transforms raw commit messages and change logs into beautifully structured, coherent release notes. The system leverages two specialized contracts to analyze, cluster, and present software changes in a professional, narrative format.

## Architecture

The Release-Note-Poet system consists of two primary smart contracts:

### 1. Changelog Summarizer (`changelog-summarizer.clar`)

Clusters commits into coherent narratives by:
- Accepting and storing commit messages with metadata
- Categorizing changes by type (feature, bugfix, refactor, etc.)
- Grouping related commits into logical clusters
- Generating summaries for each cluster
- Managing commit history and versioning

### 2. Non-Breaking Claimer (`non-breaking-claimer.clar`)

States with confidence what probably won't break by:
- Analyzing change impact levels
- Tracking breaking vs. non-breaking changes
- Providing compatibility assessments
- Maintaining version compatibility records
- Generating confidence scores for change safety

## Features

- **Commit Clustering**: Automatically groups related commits into coherent narratives
- **Change Classification**: Categorizes changes by type and impact level
- **Impact Analysis**: Evaluates whether changes are breaking or non-breaking
- **Version Tracking**: Maintains comprehensive version history
- **Narrative Generation**: Transforms technical commits into readable prose
- **Confidence Scoring**: Provides reliability metrics for compatibility claims

## Smart Contract Functions

### Changelog Summarizer

- Submit commits with metadata
- Retrieve commit clusters
- Generate narrative summaries
- Query by version or change type
- Export formatted release notes

### Non-Breaking Claimer

- Register change impact assessments
- Query compatibility status
- Retrieve confidence scores
- Track breaking change history
- Generate compatibility reports

## Use Cases

1. **Automated Release Notes**: Generate professional release notes from commit history
2. **Change Management**: Track and communicate software changes effectively
3. **Version Control**: Maintain clear records of what changed and when
4. **Impact Assessment**: Quickly identify breaking vs. non-breaking changes
5. **Developer Communication**: Transform technical jargon into user-friendly narratives

## Technical Stack

- **Blockchain**: Stacks
- **Language**: Clarity
- **Development Tool**: Clarinet
- **Testing**: Clarinet Test Suite

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Release-Note-Poet

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy contracts locally
clarinet integrate
```

## Project Structure

```
Release-Note-Poet/
├── contracts/
│   ├── changelog-summarizer.clar
│   └── non-breaking-claimer.clar
├── tests/
│   ├── changelog-summarizer_test.ts
│   └── non-breaking-claimer_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Data Models

### Commit Entry
- Commit hash
- Message/description
- Author
- Timestamp
- Change type
- Cluster ID

### Impact Assessment
- Change ID
- Breaking/non-breaking flag
- Confidence score
- Version information
- Assessment timestamp

## Security Considerations

- All state modifications require proper authorization
- Input validation on all public functions
- Immutable commit history once recorded
- Access controls for administrative functions

## Testing

Run the test suite to verify contract functionality:

```bash
clarinet test
```

Tests cover:
- Commit submission and retrieval
- Clustering logic
- Impact assessment accuracy
- Access control enforcement
- Edge cases and error handling

## Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated
- Commit messages are descriptive

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Roadmap

- [ ] Enhanced natural language processing for better narratives
- [ ] Integration with popular version control platforms
- [ ] Multi-language support for generated prose
- [ ] Advanced analytics and visualization
- [ ] API endpoints for external integration

---

**Release-Note-Poet** - Because your changes deserve better than "fixed stuff"
