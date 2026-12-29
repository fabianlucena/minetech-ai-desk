import { Router } from 'express';
import getDependency from '../dependency.js';
import checkPermissionMiddleware from '../middlewares/check_permission_middleware.js';
import multer from 'multer';

const router = Router();

let upload;

export function init() {
  const config = getDependency('config');
  upload = multer({
    limits: {
      fileSize: config.upload?.maxFileSize || 10000000,
      files: config.upload?.maxFiles || 10,
    },
  }).array('file');

  router.get('/', checkPermissionMiddleware('ragDocuments.list'), (...args) => getDependency('ragDocumentController').getList(...args));
  router.get('/status', checkPermissionMiddleware('ragDocuments.list', 'ragDocuments.read'), (...args) => getDependency('ragDocumentController').getStatus(...args));
  router.get('/:uuid/download', checkPermissionMiddleware('ragDocuments.download'), (...args) => getDependency('ragDocumentController').downloadByUuid(...args));
  router.post('/:uuid/reindex', checkPermissionMiddleware('ragDocuments.reindex'), (...args) => getDependency('ragDocumentController').reindexByUuid(...args));
  router.get('/:uuid', checkPermissionMiddleware('ragDocuments.read'), (...args) => getDependency('ragDocumentController').getByUuid(...args));
  router.post('/', checkPermissionMiddleware('ragDocuments.create'), upload, (...args) => getDependency('ragDocumentController').create(...args));
  router.put('/:uuid', checkPermissionMiddleware('ragDocuments.update'), (...args) => getDependency('ragDocumentController').updateByUuid(...args));
  router.patch('/:uuid/restore', checkPermissionMiddleware('ragDocuments.restore'), (...args) => getDependency('ragDocumentController').restoreByUuid(...args));
  router.delete('/:uuid', checkPermissionMiddleware('ragDocuments.delete'), (...args) => getDependency('ragDocumentController').deleteByUuid(...args));
}

export default router;