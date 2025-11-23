import { Request, Response } from 'express';
import { getCandidatesInProcessByPosition } from '../../application/services/applicationService';

/**
 * Gets all candidates in process for a specific position
 * @param req - Express request with position ID in params
 * @param res - Express response
 */
export const getCandidatesInProcess = async (req: Request, res: Response) => {
    try {
        // 1. Validate position ID
        const positionId = parseInt(req.params.id);
        if (isNaN(positionId) || positionId <= 0) {
            return res.status(400).json({
                error: 'Invalid request data',
                details: ['Position ID must be a valid positive integer']
            });
        }

        // 2. Call service
        const candidates = await getCandidatesInProcessByPosition(positionId);

        // 3. Format response with data and meta
        res.status(200).json({
            data: candidates,
            meta: {
                positionId: positionId,
                totalCandidates: candidates.length
            }
        });
    } catch (error: unknown) {
        if (error instanceof Error) {
            // Handle specific errors
            if (error.message === 'Position not found') {
                return res.status(404).json({ error: error.message });
            }
            // Other errors
            return res.status(500).json({
                error: 'Internal server error',
                message: 'An unexpected error occurred while retrieving candidates'
            });
        }
        // Unknown error
        return res.status(500).json({
            error: 'Internal server error',
            message: 'An unexpected error occurred while retrieving candidates'
        });
    }
};

