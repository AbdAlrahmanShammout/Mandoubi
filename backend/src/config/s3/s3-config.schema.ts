import Joi from 'joi';

/**
 * Validation rules for Amazon S3 product-image storage.
 */
export const s3ConfigSchema = {
  AWS_REGION: Joi.string().min(1).required(),
  AWS_ACCESS_KEY_ID: Joi.string().min(1).required(),
  AWS_SECRET_ACCESS_KEY: Joi.string().min(1).required(),
  S3_BUCKET: Joi.string().min(1).required(),
  S3_PUBLIC_BASE_URL: Joi.string().uri({ scheme: ['https'] }).required(),
} as const;
