import { ethers } from "ethers";

/**
 * Make sure that all arrays have the same non-zero length
 * @param names the names of the arrays, used in the error messages
 * @param arrays the arrays to be checked
 */
export function requireSameNonZeroLength(names: string[], arrays: unknown[][]): void {
  const nameList = names.join(", ");
  for (let i = 1; i < arrays.length; i++) {
    if (arrays[i].length != arrays[0].length) {
      throw new Error("The length of " + nameList + " are different");
    }
  }
  for (let i = 0; i < arrays.length; i++) {
    if (arrays[i].length == 0) {
      throw new Error("The length of " + nameList + " are zero");
    }
  }
}

/**
 * Make sure that the array is a valid array of strings
 * @param name the name of the array, used in the error message
 * @param array the array to be checked
 */
export function requireStringArray(name: string, array: string[]): void {
  for (let i = 0; i < array.length; i++) {
    if (typeof array[i] != "string") {
      throw new Error("The " + name + " is not a valid array of strings");
    }
  }
}

/**
 * Make sure that the array is a valid array of address strings
 * @param name the name of the array, used in the error message
 * @param array the array to be checked
 */
export function requireAddressArray(name: string, array: string[]): void {
  for (let i = 0; i < array.length; i++) {
    if (typeof array[i] != "string" || ethers.utils.isAddress(array[i]) == false) {
      throw new Error("The " + name + " is not a valid array of address strings");
    }
  }
}

/**
 * Convert each number of the array into a bigint in place, and make sure that
 * every element of the array is a bigint
 * @param name the name of the array, used in the error message
 * @param array the array to be converted and checked
 */
export function toBigIntArray(name: string, array: bigint[] | number[]): bigint[] {
  const result: bigint[] = [];
  for (let i = 0; i < array.length; i++) {
    const value = array[i];
    if (typeof value === "number") {
      result.push(BigInt(value));
    } else if (typeof value === "bigint") {
      result.push(value);
    } else {
      throw new Error("The " + name + " is not a valid array of bigints");
    }
  }
  return result;
}
