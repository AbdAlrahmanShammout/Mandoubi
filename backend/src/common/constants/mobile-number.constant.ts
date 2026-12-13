/**
 * Syrian mobile numbers: the prefix 09 followed by exactly eight digits.
 */
export const MOBILE_NUMBER_PATTERN = /^09[0-9]{8}$/;
/** Digits the person types after the fixed 09 prefix. */
export const MOBILE_NUMBER_LOCAL_LENGTH = 8;
/** Fixed prefix stored with every mobile number. */
export const MOBILE_NUMBER_PREFIX = '09';
