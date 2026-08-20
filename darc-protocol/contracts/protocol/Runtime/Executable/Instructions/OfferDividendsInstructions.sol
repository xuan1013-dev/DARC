// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.9;
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "../../../MachineState.sol";
import "../../../MachineStateManager.sol";
import "../../../Plugin/PluginSystem.sol";
import "@openzeppelin/contracts-upgradeable/utils/math/SafeMathUpgradeable.sol";
import "../../../Plugin/Plugin.sol";
import "../../../Utilities/ErrorMsg.sol";

contract OfferDividendsInstructions is MachineStateManager {

    /**
   * @notice Offer dividends to the DARC
   * @param operation The operation to be executed (which is not used at this moment)
   * @param bIsSandbox The boolean flag that indicates if the operation is executed in sandbox
   */
  function op_OFFER_DIVIDENDS(Operation memory operation, bool bIsSandbox) internal {
    MachineState storage state = machineStateOf(bIsSandbox);
    // make sure that the dividend per myriad per transaction is less than 10000
    require(state.machineStateParameters.dividendPermyriadPerTransaction < 10000, 
      ErrorMsg.By(15));

    // make sure that cycle counter is less than the threashold
    require(state.machineStateParameters.dividendCycleCounter >= 
      state.machineStateParameters.dividendCycleOfTransactions, ErrorMsg.By(16));

    // 1. calculate the total amount of dividends to be offered
    bool bIsValid = true;
    uint256 totalDividends = 0;

    (bIsValid, totalDividends) = SafeMathUpgradeable.tryMul(
      state.machineStateParameters.currentCashBalanceForDividends,
      state.machineStateParameters.dividendPermyriadPerTransaction);

    (bIsValid, totalDividends) = SafeMathUpgradeable.tryDiv(
    totalDividends,
    10000);
    require (bIsValid, ErrorMsg.By(12));



    // 2. calculate the total dividends weight of all dividendable tokens
    uint256 totalDividendsWeight = 0;
    uint256 ithTotalWeights = 0;
    for (uint256 index=0; index < state.tokenList.length; index++) {
      ithTotalWeights = 0;
      if (state.tokenList[index].bIsInitialized == false) {
        break;
      }
      (bIsValid, ithTotalWeights) = SafeMathUpgradeable.tryMul(
        sumDividendWeightForTokenClass(bIsSandbox, index),
        state.tokenList[index].dividendWeight);
      require(bIsValid, ErrorMsg.By(12));

      (bIsValid, totalDividendsWeight) = SafeMathUpgradeable.tryAdd(
        totalDividendsWeight,
        ithTotalWeights);
      require(bIsValid, ErrorMsg.By(12));
    }

    // 3. calculate the cash dividend per unit
    uint256 cashPerUnit = currentDividendPerUnit(bIsSandbox);

    // 4. calculate the cash dividend per unit for each token, add dividends to 
    // each address withdrawable balance

    address[] memory newTokenOwners = new address[](dividendBufferSize);
    uint256 pt = 0;
    uint256 dividends = 0;
    for (uint256 index=0; index<state.tokenList.length; index++) {
      if (state.tokenList[index].bIsInitialized == false) {
        break;
      }

      if (state.tokenList[index].dividendWeight == 0) {
        continue;
      }

      // go through each level of tokens
      for (uint256 tokenOwnerId =0; tokenOwnerId < state.tokenList[index].ownerList.length; tokenOwnerId++){
        // get total amount of current level of tokens by current token owner
        // and get the total dividends
        address owner = state.tokenList[index].ownerList[tokenOwnerId];


        (bIsValid, dividends) = SafeMathUpgradeable.tryMul(
          state.tokenList[index].tokenBalance[owner],
          cashPerUnit);
        require(bIsValid, ErrorMsg.By(12));

        (bIsValid, dividends) = SafeMathUpgradeable.tryMul(
          dividends,
          state.tokenList[index].dividendWeight
        );
        require(bIsValid, ErrorMsg.By(12));

        // add the dividends to the withdrawable balance of the address
        (bIsValid, state.withdrawableDividendMap[owner]) = SafeMathUpgradeable.tryAdd(
          state.withdrawableDividendMap[owner],
          dividends);

        require(bIsValid, ErrorMsg.By(12));


        // add to the withdrawableDividendOwnerList
        newTokenOwners[pt] = owner;
        pt++;
      }
    }

    uint256 newTokenOwnersSize = pt;
    // 5. copy all members from newTokenOwners to withdrawableDividendOwnerList
    // but make sure that there is no duplicate. If there is duplicate, then
    // just skip it and continue
    address[] memory uniqueNewTokenOwners = new address[](newTokenOwnersSize);
    uint256 uniqueNewTokenOwnersIndex = 0;

    // go through each element in newTokenOwners
    for (uint256 index=0; index<newTokenOwnersSize; index++) {
      bool bIsDuplicate = false;

      // go through each existing element in uniqueNewTokenOwners
      // if there is a duplicate, then skip it
      for (uint256 j=0; j<uniqueNewTokenOwnersIndex; j++) {
        if (newTokenOwners[index] == uniqueNewTokenOwners[j]) {
          bIsDuplicate = true;
          break;
        }
      }

      if (bIsDuplicate == false) {
        uniqueNewTokenOwners[uniqueNewTokenOwnersIndex] = newTokenOwners[index];
        uniqueNewTokenOwnersIndex++;
      }
    }


    // 6. update the withdrawableDividendOwnerList, merge the unique elements
    address[] memory finalDividendsList = new address[](uniqueNewTokenOwnersIndex + state.withdrawableDividendOwnerList.length);
    uint256 finalDividendsListIndex = 0;

    // add the existing elements in withdrawableDividendOwnerList
    for (uint256 index=0; index<state.withdrawableDividendOwnerList.length; index++) {
      finalDividendsList[finalDividendsListIndex] = state.withdrawableDividendOwnerList[index];
      finalDividendsListIndex++;
    }

    // add the unique elements from uniqueNewTokenOwners to finalDividendsList
    // but make sure that there is no duplicate. If there is duplicate, then
    // just skip it and continue
    for (uint256 index=0; index<uniqueNewTokenOwnersIndex; index++) {
      bool bIsDuplicate = false;

      // go through each existing element in finalDividendsList
      // if there is a duplicate, then skip it
      for (uint256 j=0; j<finalDividendsListIndex; j++) {
        if (uniqueNewTokenOwners[index] == finalDividendsList[j]) {
          bIsDuplicate = true;
          break;
        }
      }

      if (bIsDuplicate == false) {
        finalDividendsList[finalDividendsListIndex] = uniqueNewTokenOwners[index];
        finalDividendsListIndex++;
      }
    }

    // 7. update the withdrawableDividendOwnerList
    state.withdrawableDividendOwnerList = finalDividendsList;

    // 8. reset the total cash balance for dividends and dividends counter
    state.machineStateParameters.currentCashBalanceForDividends = 0;
    state.machineStateParameters.dividendCycleCounter = 0;
  }
}