A comprehensive smart contract system for tracking and analyzing member sentiment in Decentralized Autonomous Organizations (DAOs) using the Stacks blockchain and Clarity smart contracts.

## Overview

MoodAI is a DAO governance tool that monitors member sentiment, voting patterns, and engagement levels to provide insights into the health and direction of decentralized communities. The system tracks emotional indicators, proposal reactions, and participation metrics to help DAO leaders make data-driven governance decisions.

## Features

### Core Functionality
- **Sentiment Tracking**: Record and analyze member emotional responses to proposals
- **Voting Pattern Analysis**: Monitor voting behavior and participation rates
- **Member Engagement Scoring**: Calculate engagement scores based on activity
- **Proposal Sentiment Analytics**: Track sentiment changes over proposal lifecycles
- **Member Reputation System**: Build reputation scores based on constructive participation

### Key Components
- **Sentiment Registration**: Members can register their sentiment on proposals
- **Mood Aggregation**: Aggregate sentiment data across the DAO
- **Engagement Metrics**: Track member participation and activity levels
- **Sentiment History**: Maintain historical sentiment data for trend analysis
- **Admin Controls**: Administrative functions for DAO management

## Smart Contract Architecture

The MoodAI system consists of a single comprehensive smart contract:

- **sentiment-analyzer.clar**: Main contract handling all sentiment tracking and analysis

## Data Types

### Sentiment Types
- `positive`: Favorable sentiment towards proposals
- `neutral`: Neutral stance on proposals  
- `negative`: Unfavorable sentiment towards proposals
- `excited`: High enthusiasm for proposals
- `concerned`: Worried about proposal implications

### Member Status
- `active`: Regularly participating members
- `inactive`: Members with low recent activity
- `new`: Recently joined members
- `veteran`: Long-term active members

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js and npm

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd moodai
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### For DAO Members

1. **Register Sentiment**: Submit your emotional response to active proposals
2. **Vote with Context**: Add sentiment context to your votes
3. **View Analytics**: Access sentiment trends and DAO health metrics
4. **Track Engagement**: Monitor your participation and reputation scores

### For DAO Administrators

1. **Create Proposals**: Initialize new proposals for sentiment tracking
2. **Monitor Sentiment**: Track real-time sentiment changes
3. **Generate Reports**: Access comprehensive sentiment analytics
4. **Manage Members**: Handle member status and permissions

## API Reference

### Public Functions

- `register-sentiment`: Record member sentiment on proposals
- `submit-vote-with-sentiment`: Vote with sentiment context
- `get-proposal-sentiment`: Retrieve aggregated proposal sentiment
- `get-member-engagement`: Check member engagement scores
- `get-sentiment-history`: Access historical sentiment data

### Read-Only Functions

- `get-dao-health-score`: Calculate overall DAO health metrics
- `get-member-reputation`: Retrieve member reputation scores
- `get-proposal-analytics`: Access detailed proposal analytics
- `get-sentiment-trends`: View sentiment trending data

## Testing

Run the test suite:
```bash
clarinet test
```

The tests cover:
- Sentiment registration and validation
- Voting with sentiment context
- Engagement score calculations
- Member reputation tracking
- Administrative functions

## Configuration

### Clarinet.toml
The project configuration includes:
- Contract deployment settings
- Network configurations (Devnet, Testnet, Mainnet)
- Test environment setup

### Package.json
Node.js dependencies and scripts for development workflow.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests to ensure functionality
5. Submit a pull request

## Security Considerations

- All sentiment data is public on the blockchain
- Member privacy is maintained through pseudonymous addresses
- Administrative functions are protected by access controls
- Input validation prevents malicious data submission

## Roadmap

- [ ] Advanced sentiment analysis algorithms
- [ ] Cross-DAO sentiment comparisons
- [ ] Integration with external governance platforms
- [ ] Mobile app for sentiment tracking
- [ ] Machine learning sentiment prediction

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support:
- Create an issue in the GitHub repository
- Join our Discord community
- Check the documentation wiki

---

**MoodAI** - Empowering DAOs with emotional intelligence and sentiment insights.