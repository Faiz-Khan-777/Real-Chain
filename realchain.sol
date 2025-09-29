// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title RealChain
 * @dev Decentralized Real Estate Tokenization and Trading Platform
 */
contract RealChain {
    
    struct Property {
        uint256 id;
        string propertyAddress;
        uint256 totalValue;
        uint256 tokenSupply;
        uint256 tokensAvailable;
        address owner;
        bool isListed;
        uint256 pricePerToken;
    }
    
    mapping(uint256 => Property) public properties;
    mapping(address => mapping(uint256 => uint256)) public investorTokens;
    mapping(address => uint256[]) public investorProperties;
    
    uint256 public propertyCount;
    
    event PropertyListed(uint256 indexed propertyId, string propertyAddress, uint256 totalValue, uint256 tokenSupply);
    event TokensPurchased(address indexed buyer, uint256 indexed propertyId, uint256 tokenAmount, uint256 totalCost);
    event PropertyDelisted(uint256 indexed propertyId);

    modifier onlyOwner(uint256 _propertyId) {
        require(msg.sender == properties[_propertyId].owner, "Not property owner");
        _;
    }

    /**
     * @dev List a new property on the platform
     */
    function listProperty(
        string memory _propertyAddress,
        uint256 _totalValue,
        uint256 _tokenSupply
    ) public returns (uint256) {
        require(_totalValue > 0, "Property value must be greater than 0");
        require(_tokenSupply > 0, "Token supply must be greater than 0");
        
        propertyCount++;
        
        properties[propertyCount] = Property({
            id: propertyCount,
            propertyAddress: _propertyAddress,
            totalValue: _totalValue,
            tokenSupply: _tokenSupply,
            tokensAvailable: _tokenSupply,
            owner: msg.sender,
            isListed: true,
            pricePerToken: _totalValue / _tokenSupply
        });
        
        emit PropertyListed(propertyCount, _propertyAddress, _totalValue, _tokenSupply);
        return propertyCount;
    }
    
    /**
     * @dev Purchase fractional tokens of a listed property
     */
    function purchaseTokens(uint256 _propertyId, uint256 _tokenAmount) public payable {
        Property storage property = properties[_propertyId];
        
        require(property.isListed, "Property is not listed");
        require(_tokenAmount > 0, "Token amount must be greater than 0");
        require(property.tokensAvailable >= _tokenAmount, "Not enough tokens available");
        
        uint256 totalCost = property.pricePerToken * _tokenAmount;
        require(msg.value >= totalCost, "Insufficient payment");
        
        property.tokensAvailable -= _tokenAmount;
        investorTokens[msg.sender][_propertyId] += _tokenAmount;

        if (investorTokens[msg.sender][_propertyId] == _tokenAmount) {
            investorProperties[msg.sender].push(_propertyId);
        }

        // Safe Ether transfer
        (bool sent, ) = payable(property.owner).call{value: totalCost}("");
        require(sent, "Payment failed");
        
        // Refund extra ETH
        if (msg.value > totalCost) {
            (bool refundSent, ) = payable(msg.sender).call{value: msg.value - totalCost}("");
            require(refundSent, "Refund failed");
        }
        
        emit TokensPurchased(msg.sender, _propertyId, _tokenAmount, totalCost);
    }
    
    /**
     * @dev Get investment details for an investor
     */
    function getInvestmentDetails(address _investor, uint256 _propertyId) 
        public 
        view 
        returns (uint256 tokensOwned, uint256 investmentValue, uint256 ownershipPercentage) 
    {
        Property memory property = properties[_propertyId];
        tokensOwned = investorTokens[_investor][_propertyId];
        investmentValue = tokensOwned * property.pricePerToken;
        ownershipPercentage = (tokensOwned * 100) / property.tokenSupply;
    }
    
    /**
     * @dev Get all properties an investor has tokens in
     */
    function getInvestorProperties(address _investor) public view returns (uint256[] memory) {
        return investorProperties[_investor];
    }
    
    /**
     * @dev Get property details
     */
    function getPropertyDetails(uint256 _propertyId) 
        public 
        view 
        returns (
            string memory propertyAddress,
            uint256 totalValue,
            uint256 tokenSupply,
            uint256 tokensAvailable,
            address owner,
            bool isListed,
            uint256 pricePerToken
        ) 
    {
        Property memory property = properties[_propertyId];
        return (
            property.propertyAddress,
            property.totalValue,
            property.tokenSupply,
            property.tokensAvailable,
            property.owner,
            property.isListed,
            property.pricePerToken
        );
    }
}
