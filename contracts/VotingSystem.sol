// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {FHE} from "@fhevm/solidity/lib/FHE.sol";
import {euint32} from "@fhevm/solidity/lib/FHE.sol";

// voting system with encrypted votes
contract VotingSystem is ZamaEthereumConfig {
    using FHE for euint32;
    
    struct Ballot {
        address creator;
        string question;
        string[] options;
        uint256 endTime;
        bool ended;
    }
    
    struct Vote {
        address voter;
        euint32 choice;      // encrypted choice index
        uint256 timestamp;
    }
    
    mapping(uint256 => Ballot) public ballots;
    mapping(uint256 => Vote[]) public votes;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    mapping(uint256 => euint32[]) public optionCounts;  // encrypted counts per option
    uint256 public ballotCounter;
    
    event BallotCreated(uint256 indexed ballotId, address creator);
    event VoteCast(uint256 indexed ballotId, address voter);
    event BallotEnded(uint256 indexed ballotId);
    
    function createBallot(
        string memory question,
        string[] memory options,
        uint256 duration
    ) external returns (uint256 ballotId) {
        ballotId = ballotCounter++;
        ballots[ballotId] = Ballot({
            creator: msg.sender,
            question: question,
            options: options,
            endTime: block.timestamp + duration,
            ended: false
        });
        
        // initialize option counts
        optionCounts[ballotId] = new euint32[](options.length);
        for (uint256 i = 0; i < options.length; i++) {
            optionCounts[ballotId][i] = FHE.asEuint32(0);
        }
        
        emit BallotCreated(ballotId, msg.sender);
    }
    
    function castVote(uint256 ballotId, euint32 encryptedChoice) external {
        Ballot storage ballot = ballots[ballotId];
        require(!ballot.ended, "Ballot ended");
        require(block.timestamp < ballot.endTime, "Ballot expired");
        require(!hasVoted[ballotId][msg.sender], "Already voted");
        
        votes[ballotId].push(Vote({
            voter: msg.sender,
            choice: encryptedChoice,
            timestamp: block.timestamp
        }));
        
        hasVoted[ballotId][msg.sender] = true;
        
        // increment option count (simplified - would need proper matching)
        // optionCounts[ballotId][choiceIndex] = optionCounts[ballotId][choiceIndex] + FHE.asEuint32(1);
        
        emit VoteCast(ballotId, msg.sender);
    }
    
    function endBallot(uint256 ballotId) external {
        Ballot storage ballot = ballots[ballotId];
        require(ballot.creator == msg.sender, "Not creator");
        require(!ballot.ended, "Already ended");
        require(block.timestamp >= ballot.endTime, "Still active");
        
        ballot.ended = true;
        emit BallotEnded(ballotId);
    }
}

