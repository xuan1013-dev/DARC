import {OperationStruct} from "../struct/basicTypes";
import {requireAddressArray, requireSameNonZeroLength, toBigIntArray} from "./opcodeParamUtils";

export function op_batch_mint_tokens(addressArray: string[], tokenClass: bigint[], amountArray: bigint[]): OperationStruct {
  // make sure the length of addressArray and amountArray are the same and not zero
  requireSameNonZeroLength(["addressArray", "amountArray"], [addressArray, amountArray]);
  // make sure address array is valid array of address strings
  requireAddressArray("addressArray", addressArray);
  // make sure amount array and token class are valid bigints or numbers, and if it is number, convert it to bigint
  const amounts = toBigIntArray("amountArray", amountArray);
  const tokenClasses = toBigIntArray("tokenClass", tokenClass);

  //create the operation
  let operation = {
    operatorAddress: "",
    opcode: 1, // mint token
    param: {
      UINT256_ARRAY: [],
      ADDRESS_ARRAY: [],
      STRING_ARRAY: [],
      BOOL_ARRAY: [],
      VOTING_RULE_ARRAY: [],

      PLUGIN_ARRAY: [],
      PARAMETER_ARRAY: [],
      UINT256_2DARRAY: [
        tokenClasses,
        amounts
      ],
      ADDRESS_2DARRAY: [
        addressArray
      ]
    }
  };

  return operation;

}
