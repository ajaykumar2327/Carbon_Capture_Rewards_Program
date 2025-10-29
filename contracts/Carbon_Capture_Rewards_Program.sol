// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Carbon Capture Rewards Program
 * @dev Smart contract for incentivizing carbon capture activities
 */
contract Project {
    
    // Struct to store participant information
    struct Participant {
        address walletAddress;
        uint256 totalCarbonCaptured; // in kg
        uint256 rewardsEarned; // in tokens
        uint256 lastCaptureTimestamp;
        bool isRegistered;
    }
    
    // Struct to store carbon capture records
    struct CaptureRecord {
        address participant;
        uint256 amount; // kg of CO2 captured
        uint256 timestamp;
        string verificationHash; // IPFS hash or verification ID
        bool verified;
    }
    
    // State variables
    address public owner;
    uint256 public rewardRate; // tokens per kg of CO2
    uint256 public totalCarbonCaptured;
    uint256 public totalRewardsDistributed;
    
    // Mappings
    mapping(address => Participant) public participants;
    mapping(uint256 => CaptureRecord) public captureRecords;
    uint256 public recordCount;
    
    // Events
    event ParticipantRegistered(address indexed participant, uint256 timestamp);
    event CarbonCaptureRecorded(address indexed participant, uint256 amount, uint256 recordId);
    event RewardsClaimed(address indexed participant, uint256 amount);
    event CaptureVerified(uint256 indexed recordId, address verifier);
    
    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    modifier onlyRegistered() {
        require(participants[msg.sender].isRegistered, "Participant not registered");
        _;
    }
    
    /**
     * @dev Constructor to initialize the contract
     * @param _rewardRate Initial reward rate (tokens per kg of CO2)
     */
    constructor(uint256 _rewardRate) {
        owner = msg.sender;
        rewardRate = _rewardRate;
        totalCarbonCaptured = 0;
        totalRewardsDistributed = 0;
        recordCount = 0;
    }
    
    /**
     * @dev Core Function 1: Register as a participant in the program
     */
    function registerParticipant() external {
        require(!participants[msg.sender].isRegistered, "Already registered");
        
        participants[msg.sender] = Participant({
            walletAddress: msg.sender,
            totalCarbonCaptured: 0,
            rewardsEarned: 0,
            lastCaptureTimestamp: 0,
            isRegistered: true
        });
        
        emit ParticipantRegistered(msg.sender, block.timestamp);
    }
    
    /**
     * @dev Core Function 2: Record carbon capture activity
     * @param _amount Amount of CO2 captured in kg
     * @param _verificationHash IPFS hash or verification document ID
     */
    function recordCarbonCapture(uint256 _amount, string memory _verificationHash) 
        external 
        onlyRegistered 
    {
        require(_amount > 0, "Amount must be greater than zero");
        require(bytes(_verificationHash).length > 0, "Verification hash required");
        
        // Create capture record
        captureRecords[recordCount] = CaptureRecord({
            participant: msg.sender,
            amount: _amount,
            timestamp: block.timestamp,
            verificationHash: _verificationHash,
            verified: false
        });
        
        emit CarbonCaptureRecorded(msg.sender, _amount, recordCount);
        recordCount++;
    }
    
    /**
     * @dev Core Function 3: Claim rewards for verified carbon capture
     * @param _recordId The ID of the capture record to claim rewards for
     */
    function claimRewards(uint256 _recordId) external onlyRegistered {
        require(_recordId < recordCount, "Invalid record ID");
        CaptureRecord storage record = captureRecords[_recordId];
        
        require(record.participant == msg.sender, "Not your record");
        require(record.verified, "Record not verified yet");
        
        uint256 rewardAmount = record.amount * rewardRate;
        
        // Update participant data
        participants[msg.sender].totalCarbonCaptured += record.amount;
        participants[msg.sender].rewardsEarned += rewardAmount;
        participants[msg.sender].lastCaptureTimestamp = block.timestamp;
        
        // Update global statistics
        totalCarbonCaptured += record.amount;
        totalRewardsDistributed += rewardAmount;
        
        // Mark record as claimed by setting amount to 0
        record.amount = 0;
        
        emit RewardsClaimed(msg.sender, rewardAmount);
    }
    
    /**
     * @dev Verify a carbon capture record (only owner/verifier can call)
     * @param _recordId The ID of the record to verify
     */
    function verifyCaptureRecord(uint256 _recordId) external onlyOwner {
        require(_recordId < recordCount, "Invalid record ID");
        require(!captureRecords[_recordId].verified, "Already verified");
        
        captureRecords[_recordId].verified = true;
        
        emit CaptureVerified(_recordId, msg.sender);
    }
    
    /**
     * @dev Get participant details
     * @param _participant Address of the participant
     */
    function getParticipantDetails(address _participant) 
        external 
        view 
        returns (
            uint256 totalCaptured,
            uint256 rewards,
            uint256 lastCapture,
            bool registered
        ) 
    {
        Participant memory p = participants[_participant];
        return (
            p.totalCarbonCaptured,
            p.rewardsEarned,
            p.lastCaptureTimestamp,
            p.isRegistered
        );
    }
    
    /**
     * @dev Update reward rate (only owner)
     * @param _newRate New reward rate
     */
    function updateRewardRate(uint256 _newRate) external onlyOwner {
        require(_newRate > 0, "Rate must be positive");
        rewardRate = _newRate;
    }
    
    /**
     * @dev Get program statistics
     */
    function getProgramStats() 
        external 
        view 
        returns (
            uint256 totalCaptured,
            uint256 totalRewards,
            uint256 currentRate,
            uint256 totalRecords
        ) 
    {
        return (
            totalCarbonCaptured,
            totalRewardsDistributed,
            rewardRate,
            recordCount
        );
    }
}
