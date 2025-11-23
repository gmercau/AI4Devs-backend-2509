import { Router } from 'express';
import { getCandidatesInProcess } from '../presentation/controllers/positionController';

const router = Router();

router.get('/:id/candidates', getCandidatesInProcess);

export default router;

