// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.9;
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "../../../MachineState.sol";
import "../../../MachineStateManager.sol";
import "../../../Plugin/PluginSystem.sol";
import "@openzeppelin/contracts-upgradeable/utils/math/SafeMathUpgradeable.sol";
import "../../../Plugin/Plugin.sol";
import "../../../Utilities/ErrorMsg.sol";
import "../../../TokenOwnerListManager.sol";

/**
 * @title Implementation of all token-related operation
 * @author DARC Team
 * @notice null
 */

contract TokenInstructions is MachineStateManager, TokenOwnerListManager{
  /**
   * @notice The function that executes the BATCH_MINT_TOKENS operation
   * @param operation the operation index to be executed
   * @param bIsSandbox the boolean flag that indicates if the operation is executed in sandbox
   */
  function op_BATCH_MINT_TOKENS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // parameter 1 is the array of target address to be minted
    address[] memory target = operation.param.ADDRESS_2DARRAY[0];
    // pamaeter 2 is the array of token class to be minted
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    // parameter 3 is the array of amount to be minted
    uint256[] memory amount = operation.param.UINT256_2DARRAY[1];

    require(target.length == tokenClass.length, "The length of target and tokenClass is not equal");
    require(target.length == amount.length, "The length of target and amount is not equal");

    bool bIsValid = false;
    for (uint256 i = 0; i < target.length; i++) {
      require(state.tokenList[tokenClass[i]].bIsInitialized == true, "The token class is not initialized");

      (bIsValid, state.tokenList[tokenClass[i]].totalSupply) = 
      SafeMathUpgradeable.tryAdd( amount[i],
        state.tokenList[tokenClass[i]].totalSupply);
      require(bIsValid, "The total supply of the token is overflow");

      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[target[i]]) =
      SafeMathUpgradeable.tryAdd( amount[i],
        state.tokenList[tokenClass[i]].tokenBalance[target[i]]);
      require(bIsValid, "The balance of the token is overflow");
    }

    // then update the token owner list for each token level
    // first get all the token levels
    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueTarget = removeDuplicateAddressFromArray(target);

    // then go through each token level and update the token owner list
    address[] memory empty = new address[](0);
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, uniqueTarget, empty, uniqueTokenLevelList[i]);
    }
  } 

  /**
   * @notice Batch pay to mint tokens
   * @param operation the operation to be executed
   * @param bIsSandbox if the operation is executed in sandbox
   */
  function op_BATCH_PAY_TO_MINT_TOKENS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);

    /**
     * @notice Batch Pay to Mint Tokens Operation
     * @param ADDRESS_2DARRAY[0] address[] addressArray: the array of the address to mint tokens
     * @param UINT256_2DARRAY[0] uint256[] tokenClassArray: the array of the token class index to mint tokens
     * @param UINT256_2DARRAY[1] uint256[] amountArray: the array of the amount to mint tokens
     * @param UINT256_2DARRAY[2] uint256[] priceArray: the price of each token class to mint, 
     *                                                 which is not used in this function
     * ID:20
     */
    address[] memory target = operation.param.ADDRESS_2DARRAY[0];
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    uint256[] memory amount = operation.param.UINT256_2DARRAY[1];

    require(target.length == tokenClass.length, "The length of target and tokenClass is not equal");
    require(target.length == amount.length, "The length of target and amount is not equal");

    bool bIsValid = false;
    for (uint256 i = 0; i < target.length; i++) {
      (bIsValid, state.tokenList[tokenClass[i]].totalSupply) = 
      SafeMathUpgradeable.tryAdd( amount[i],
        state.tokenList[tokenClass[i]].totalSupply);
      require(bIsValid, "The total supply of the token is overflow");

      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[target[i]]) =
      SafeMathUpgradeable.tryAdd( amount[i],
        state.tokenList[tokenClass[i]].tokenBalance[target[i]]);
      require(bIsValid, "The balance of the token is overflow");
    }

    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueTarget = removeDuplicateAddressFromArray(target);

    // then go through each token level and update the token owner list
    address[] memory empty = new address[](0);
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, uniqueTarget, empty, uniqueTokenLevelList[i]);
    }

  }

  /**
   * @notice The function that executes the BATCH_CREATE_TOKEN_CLASS operation
   * @param operation the operation index to be executed
   * @param bIsSandbox the boolean flag that indicates if the operation is executed in sandbox
   */

  function op_BATCH_CREATE_TOKEN_CLASS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // parameter 1 is the array of token info to be created
    string[] memory tokenInfo = operation.param.STRING_ARRAY;
    // parameter 2 is the array of token index array to be created
    uint256[] memory tokenIndexArray = operation.param.UINT256_2DARRAY[0];
    // parameter 3 is the array of token voting power to be created
    uint256[] memory tokenVotingPower = operation.param.UINT256_2DARRAY[1];
    // parameter 4 is the array of token dividend weight to be created
    uint256[] memory tokenDividendWeight = operation.param.UINT256_2DARRAY[2];

    //check if the length of the parameters are equal
    require(tokenInfo.length == tokenIndexArray.length, "The length of tokenInfo and tokenIndexArray is not equal");
    require(tokenInfo.length == tokenVotingPower.length, "The length of tokenInfo and tokenVotingPower is not equal");
    require(tokenInfo.length == tokenDividendWeight.length, "The length of tokenInfo and tokenDividendWeight is not equal");
    
    // the index of the token to be created
    uint256 pt = 0;

    // create number of tokens from the current token index to the max token index with uninitialized parameters
    for (pt = 0 ; pt < tokenIndexArray.length ; pt++) {
      require(state.tokenList[tokenIndexArray[pt]].bIsInitialized == false, "The token is already initialized");
      state.tokenList[tokenIndexArray[pt]].bIsInitialized = true;
      state.tokenList[tokenIndexArray[pt]].tokenInfo = tokenInfo[pt];
      state.tokenList[tokenIndexArray[pt]].votingWeight = tokenVotingPower[pt];
      state.tokenList[tokenIndexArray[pt]].dividendWeight = tokenDividendWeight[pt];
      state.tokenList[tokenIndexArray[pt]].totalSupply = 0;
    }
  }

  /**
   * @notice The function that executes the BATCH_TRANSFER_TOKENS operation
   * @param operation The operation to be executed
   * @param bIsSandbox The flag to indicate if the operation is being executed in sandbox
   */
  function op_BATCH_TRANSFER_TOKENS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // parameter 1 is the array of address to transfer to
    address[] memory target = operation.param.ADDRESS_2DARRAY[0];
    // parameter 2 is the array of token class to transfer
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    // parameter 3 is the array of amount to be transferred
    uint256[] memory amount = operation.param.UINT256_2DARRAY[1];

    require(target.length == tokenClass.length, ErrorMsg.By(1));
    require(target.length == amount.length, ErrorMsg.By(1));

    bool bIsValid = false;
    // make sure that the operator has enough balance to transfer for each token class
    for (uint256 i=0;i<target.length;i++){
      require(state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress] >= amount[i], ErrorMsg.By(2));
    }

    // start transferring tokens: deduct from the operator first, then add to the target address
    for(uint256 i=0;i<target.length;i++){
      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress]) = 
      SafeMathUpgradeable.trySub(state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress], amount[i]);
      require(bIsValid, ErrorMsg.By(2));
      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[target[i]]) = 
      SafeMathUpgradeable.tryAdd(state.tokenList[tokenClass[i]].tokenBalance[target[i]], amount[i]);
      require(bIsValid, ErrorMsg.By(4));
    }

    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueToAdd = removeDuplicateAddressFromArray(target);
    address[] memory uniqueToRemove = new address[](1);
    uniqueToRemove[0] = operation.operatorAddress;

    // then go through each token level and update the token owner list
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, uniqueToAdd, uniqueToRemove, uniqueTokenLevelList[i]);
    }
  }

  /**
   * The function that executes the BATCH_TRANSFER_TOKENS_FROM_TO operation
   * @param operation The operation to be executed
   * @param bIsSandbox The flag to indicate if the operation is being executed in sandbox
   */
  function op_BATCH_TRANSFER_TOKENS_FROM_TO(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // param 1 is the array of address that the tokens are transferred from
    address[] memory fromAddr = operation.param.ADDRESS_2DARRAY[0];
    // param 2 is the array of address that the tokens are transferred to
    address[] memory toAddr = operation.param.ADDRESS_2DARRAY[1];
    // param 3 is the array of token class to transfer
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    // param 4 is the array of amount to be transferred
    uint256[] memory amount = operation.param.UINT256_2DARRAY[1];

    require (fromAddr.length == toAddr.length, ErrorMsg.By(1));
    require (fromAddr.length == tokenClass.length, ErrorMsg.By(1));
    require (fromAddr.length == amount.length, ErrorMsg.By(1));


    bool bIsValid = true;

    // make sure that the fromAddr has enough balance to transfer for each token class
    for (uint256 i=0;i<fromAddr.length;i++){
      require(state.tokenList[tokenClass[i]].tokenBalance[fromAddr[i]] >= amount[i], ErrorMsg.By(2));
    }

    // start transferring tokens: deduct from the fromAddr first, then add to the toAddr
    for (uint256 i=0;i<fromAddr.length;i++) {
      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[fromAddr[i]]) = 
      SafeMathUpgradeable.trySub(state.tokenList[tokenClass[i]].tokenBalance[fromAddr[i]], amount[i]);
      require(bIsValid, ErrorMsg.By(2));

      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[toAddr[i]]) = 
      SafeMathUpgradeable.tryAdd(state.tokenList[tokenClass[i]].tokenBalance[toAddr[i]], amount[i]);
    }

    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueToAdd = removeDuplicateAddressFromArray(toAddr);
    address[] memory uniqueToRemove = removeDuplicateAddressFromArray(fromAddr);

    // then go through each token level and update the token owner list
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, uniqueToAdd, uniqueToRemove, uniqueTokenLevelList[i]);
    }
  }

  /**
   * @notice The function that executes the BATCH_PAY_TO_TRANSFER_TOKENS operation
   * @param operation The operation to be executed
   * @param bIsSandbox The flag to indicate if the operation is being executed in sandbox
   */
  function op_BATCH_PAY_TO_TRANSFER_TOKENS (Operation memory operation, bool bIsSandbox) internal {
    /**
     * @notice Pay some cash to transfer tokens (can be used as product coins)
     * @param ADDRESS_2DARRAY[0] address[] toAddressArray: the array of the address to transfer token to
     * @param UINT256_2DARRAY[0] uint256[] tokenClassArray: the array of the token class index to transfer token from
     * @param UINT256_2DARRAY[1] uint256[] amountArray: the array of the amount of the token to transfer
     * @param UINT256_2DARRAY[2] uint256[] priceArray: the price of each token class to transfer, not used in this function
     * ID:21
     */
    // parameter 1 is the array of address to transfer to
    address[] memory target = operation.param.ADDRESS_2DARRAY[0];
    // parameter 2 is the array of token class to transfer
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    // parameter 3 is the array of amount to be transferred
    uint256[] memory amount = operation.param.UINT256_2DARRAY[1];

    require(target.length == tokenClass.length, ErrorMsg.By(1));
    require(target.length == amount.length, ErrorMsg.By(1));

    bool bIsValid = false;
    // make sure that the operator has enough balance to transfer for each token class
    for (uint256 i=0;i<target.length;i++){
      require(machineStateOf(bIsSandbox).tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress] >= amount[i], ErrorMsg.By(2));
    }

    // start transferring tokens: deduct from the operator first, then add to the target address
    for(uint256 i=0;i<target.length;i++){
      (bIsValid, machineStateOf(bIsSandbox).tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress]) = 
      SafeMathUpgradeable.trySub(machineStateOf(bIsSandbox).tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress], amount[i]);
      require(bIsValid, ErrorMsg.By(2));
      (bIsValid, machineStateOf(bIsSandbox).tokenList[tokenClass[i]].tokenBalance[target[i]]) = 
      SafeMathUpgradeable.tryAdd(machineStateOf(bIsSandbox).tokenList[tokenClass[i]].tokenBalance[target[i]], amount[i]);
      require(bIsValid, ErrorMsg.By(4));
    }

    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueToAdd = removeDuplicateAddressFromArray(target);
    address[] memory uniqueToRemove = new address[](1);
    uniqueToRemove[0] = operation.operatorAddress;

    // then go through each token level and update the token owner list
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, uniqueToAdd, uniqueToRemove, uniqueTokenLevelList[i]);
    }
  }

  /**
   * @notice The function that executes the BATCH_BURN_TOKENS operation
   * @param operation The operation to be executed
   * @param bIsSandbox The flag to indicate if the operation is being executed in sandbox
   */
  function op_BATCH_BURN_TOKENS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // parameter 1 is the array of token classes
    uint256[] memory tokenClass = operation.param.UINT256_2DARRAY[0];
    // parameter 2 is the array of token amounts
    uint256[] memory tokenAmount = operation.param.UINT256_2DARRAY[1];

    // check if the number of token classes and token amounts are the same
    require(tokenClass.length == tokenAmount.length, "The length of tokenClass and tokenAmount is not equal");

    bool bIsValid = true;

    // make sure that the operator has enough balance to burn for each token class
    for (uint256 i=0;i<tokenClass.length;i++){
      require(state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress] >= tokenAmount[i], ErrorMsg.By(2));
    }

    // start burning tokens: deduct from the operator first
    for (uint i=0;i<tokenClass.length;i++) {
      (bIsValid, state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress]) = 
      SafeMathUpgradeable.trySub(state.tokenList[tokenClass[i]].tokenBalance[operation.operatorAddress], tokenAmount[i]);
      require(bIsValid, ErrorMsg.By(2));
    }

    // then update the token owner list for each token level
    // first get all the token levels
    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClass);
    address[] memory uniqueTarget = new address[](1);
    uniqueTarget[0] = operation.operatorAddress;

    // then go through each token level and update the token owner list
    address[] memory empty = new address[](0);
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, empty, uniqueTarget, uniqueTokenLevelList[i]);
    }
    
  }

  /**
   * @notice The function that executes the BATCH_BURN_TOKENS_FROM operation
   * @param operation The operation to be executed
   * @param bIsSandbox The flag to indicate if the operation is being executed in sandbox
   */
  function op_BATCH_BURN_TOKENS_FROM (Operation memory operation, bool bIsSandbox) internal {
    // parameter 1 is the array of address to burn from
    address[] memory addresses = operation.param.ADDRESS_2DARRAY[0];
    // parameter 2 is the array of token classes to burn
    uint256[]memory tokenClasses = operation.param.UINT256_2DARRAY[0];  
    // parameter 3 is the array of amount to burn
    uint256[] memory amounts = operation.param.UINT256_2DARRAY[1];

    require(addresses.length == tokenClasses.length, "The length of addresses and tokenClasses is not equal");
    require(addresses.length == amounts.length, "The length of addresses and amounts is not equal");

    // make sure that each address has enough balance to burn for each token class
    bool bIsValid = false;
    for (uint256 i=0;i<addresses.length;i++){
      require(machineStateOf(bIsSandbox).tokenList[tokenClasses[i]].tokenBalance[addresses[i]] >= amounts[i], ErrorMsg.By(2));
    }

    // start burning tokens: deduct from the address first
    for(uint256 i=0;i<addresses.length;i++){
      (bIsValid, machineStateOf(bIsSandbox).tokenList[tokenClasses[i]].tokenBalance[addresses[i]]) = 
      SafeMathUpgradeable.trySub(machineStateOf(bIsSandbox).tokenList[tokenClasses[i]].tokenBalance[addresses[i]], amounts[i]);
      require(bIsValid, ErrorMsg.By(2));
    }

    // then update the token owner list for each token level
    // first get all the token levels
    uint256[] memory uniqueTokenLevelList = removeDuplicateIntFromArray(tokenClasses);
    address[] memory toRemove = removeDuplicateAddressFromArray(addresses);
  
    // then go through each token level and update the token owner list
    address[] memory empty = new address[](0);
    for (uint256 i = 0; i < uniqueTokenLevelList.length; i++) {
      updateTokenOwnerList(bIsSandbox, empty, toRemove, uniqueTokenLevelList[i]);
    }
  }

  

}