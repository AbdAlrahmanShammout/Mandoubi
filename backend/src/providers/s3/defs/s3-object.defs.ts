/**
 * Object written to Amazon S3.
 */
export interface UploadS3ObjectInput {
  readonly key: string;
  readonly body: Buffer;
  readonly contentType: string;
}
