import { describe, expect, it, jest } from '@jest/globals';
import { ResourceNotFoundException } from '@/common/exceptions/resource-not-found.exception';
import { S3ConfigService } from '@/config/s3/s3-config.service';
import { ProductEntity } from '@/modules/product/entity/product.entity';
import { ProductService } from '@/modules/product/product.service';
import { ProductRepository } from '@/modules/product/repository/product.repository';
import { S3ObjectStorageService } from '@/providers/s3/s3-object-storage.service';
import { S3StorageException } from '@/providers/s3/exceptions/s3-storage.exception';

const JPEG_BYTES = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
const PUBLIC_BASE_URL = 'https://cdn.example.com';

describe('ProductService image storage', () => {
  it('stores the uploaded image and deletes the previous object', async () => {
    const current = productWith('https://cdn.example.com/products/4/old.jpg');
    const updated = productWith('https://cdn.example.com/products/4/new.jpg');
    const repository = createRepository(current, updated);
    const storage = createStorage(updated.imageUrl as string);
    const service = createService(repository, storage);
    const actual = await service.replaceProductImage(4, { buffer: JPEG_BYTES, size: JPEG_BYTES.length });
    expect(actual.imageUrl).toBe(updated.imageUrl);
    expect(storage.uploadObject).toHaveBeenCalledTimes(1);
    expect(storage.deleteObject.mock.calls).toEqual([['products/4/old.jpg']]);
  });
  it('removes the new object when saving the image URL fails', async () => {
    const current = productWith(null);
    const repository = createRepository(current, null);
    const storage = createStorage('https://cdn.example.com/products/4/new.jpg');
    const service = createService(repository, storage);
    await expect(service.replaceProductImage(4, { buffer: JPEG_BYTES, size: JPEG_BYTES.length })).rejects.toBeInstanceOf(ResourceNotFoundException);
    expect(storage.deleteObject).toHaveBeenCalledTimes(1);
  });
  it('keeps the previous image when the upload fails', async () => {
    const current = productWith('https://cdn.example.com/products/4/old.jpg');
    const repository = createRepository(current, current);
    const storage = createStorage('https://cdn.example.com/products/4/new.jpg');
    storage.uploadObject.mockImplementation(async () => {
      throw new S3StorageException();
    });
    const service = createService(repository, storage);
    await expect(service.replaceProductImage(4, { buffer: JPEG_BYTES, size: JPEG_BYTES.length })).rejects.toBeInstanceOf(S3StorageException);
    expect(repository.update).not.toHaveBeenCalled();
    expect(storage.deleteObject).not.toHaveBeenCalled();
  });
  it('clears the stored image URL and deletes the object', async () => {
    const current = productWith('https://cdn.example.com/products/4/old.jpg');
    const updated = productWith(null);
    const repository = createRepository(current, updated);
    const storage = createStorage('https://cdn.example.com/products/4/old.jpg');
    const service = createService(repository, storage);
    const actual = await service.deleteProductImage(4);
    expect(actual.imageUrl).toBeNull();
    expect(repository.update.mock.calls).toEqual([[{ id: 4, imageUrl: null }]]);
    expect(storage.deleteObject.mock.calls).toEqual([['products/4/old.jpg']]);
  });
  it('leaves a product without an image unchanged', async () => {
    const current = productWith(null);
    const repository = createRepository(current, current);
    const storage = createStorage('https://cdn.example.com/products/4/old.jpg');
    const service = createService(repository, storage);
    const actual = await service.deleteProductImage(4);
    expect(actual.imageUrl).toBeNull();
    expect(repository.update).not.toHaveBeenCalled();
    expect(storage.deleteObject).not.toHaveBeenCalled();
  });
});

function createRepository(current: ProductEntity, updated: ProductEntity | null): {
  readonly findById: ReturnType<typeof jest.fn<(id: number) => Promise<ProductEntity>>>;
  readonly update: ReturnType<typeof jest.fn<(input: { readonly id: number; readonly imageUrl: string | null }) => Promise<ProductEntity | null>>>;
} {
  return {
    findById: jest.fn<(id: number) => Promise<ProductEntity>>().mockResolvedValue(current),
    update: jest.fn<(input: { readonly id: number; readonly imageUrl: string | null }) => Promise<ProductEntity | null>>().mockResolvedValue(updated),
  };
}

function createStorage(imageUrl: string): {
  readonly uploadObject: ReturnType<typeof jest.fn<(input: { readonly key: string }) => Promise<string>>>;
  readonly deleteObject: ReturnType<typeof jest.fn<(key: string) => Promise<void>>>;
} {
  return {
    uploadObject: jest.fn<(input: { readonly key: string }) => Promise<string>>().mockResolvedValue(imageUrl),
    deleteObject: jest.fn<(key: string) => Promise<void>>().mockResolvedValue(undefined),
  };
}

function createService(
  repository: { readonly findById: (id: number) => Promise<ProductEntity>; readonly update: (input: { readonly id: number; readonly imageUrl: string | null }) => Promise<ProductEntity | null> },
  storage: { readonly uploadObject: (input: { readonly key: string }) => Promise<string>; readonly deleteObject: (key: string) => Promise<void> },
): ProductService {
  return new ProductService(
    repository as unknown as ProductRepository,
    unusedDependency(),
    unusedDependency(),
    unusedDependency(),
    unusedDependency(),
    unusedDependency(),
    unusedDependency(),
    storage as unknown as S3ObjectStorageService,
    { publicBaseUrl: PUBLIC_BASE_URL } as S3ConfigService,
  );
}

function unusedDependency<T>(): T {
  return {} as T;
}

function productWith(imageUrl: string | null): ProductEntity {
  return { id: 4, imageUrl } as ProductEntity;
}
