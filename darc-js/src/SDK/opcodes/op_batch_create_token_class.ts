import {OperationStruct} from "../struct/basicTypes";
import {requireSameNonZeroLength, requireStringArray, toBigIntArray} from "./opcodeParamUtils";

/**
 * @notice Batch Create Token Class Operation
 * @param STRING_ARRAY[] string[] nameArray: the array of the name of the token class to create
 * @param UINT256_2DARRAY[0] uint256[] tokenIndexArray: the array of the token index of the token class to create
 * @param UINT256_2DARRAY[1] uint256[] votingWeightArray: the array of the voting weight of the token class to create
 * @param UINT256_2DARRAY[2] uint256[] dividendWeightArray: the array of the dividend weight of the token class to create
 * 
 * ID:2
*/

export function op_batch_create_token_class(
  nameArray: string[],
  tokenIndexArray: bigint[] | number[],
  votingWeightArray: bigint[] | number[],
  dividendWeightArray: bigint[] | number[]
): OperationStruct {
  // make sure all parameters are valid and the length of all arrays are the same and not zero
  requireSameNonZeroLength(
    ["nameArray", "tokenIndexArray", "votingWeightArray", "dividendWeightArray"],
    [nameArray, tokenIndexArray, votingWeightArray, dividendWeightArray]
  );
  // make sure name array is valid array of strings
  requireStringArray("nameArray", nameArray);
  // make sure token index, voting weight and dividend weight array is valid array of bigint or number, and if it is number, convert it to bigint
  const tokenIndexes = toBigIntArray("tokenIndexArray", tokenIndexArray);
  const votingWeights = toBigIntArray("votingWeightArray", votingWeightArray);
  const dividendWeights = toBigIntArray("dividendWeightArray", dividendWeightArray);

  //create the operation
  let operation = {
    operatorAddress: "", // address will be filled in later
    opcode: 2, // mint token
    param: {
      UINT256_ARRAY: [],
      ADDRESS_ARRAY: [],
      STRING_ARRAY: nameArray,
      BOOL_ARRAY: [],
      VOTING_RULE_ARRAY: [],

      PLUGIN_ARRAY: [],
      PARAMETER_ARRAY: [],
      UINT256_2DARRAY: [
        tokenIndexes,
        votingWeights,
        dividendWeights
      ],
      ADDRESS_2DARRAY: []
    }
  };
  return operation;
}