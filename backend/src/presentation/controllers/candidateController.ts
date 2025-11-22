import { Request, Response } from 'express';
import { addCandidate, findCandidateById } from '../../application/services/candidateService';
import { updateApplicationStage } from '../../application/services/applicationService';
import { validateUpdateStageData } from '../../application/validator';

export const addCandidateController = async (req: Request, res: Response) => {
    try {
        const candidateData = req.body;
        const candidate = await addCandidate(candidateData);
        res.status(201).json({ message: 'Candidate added successfully', data: candidate });
    } catch (error: unknown) {
        if (error instanceof Error) {
            res.status(400).json({ message: 'Error adding candidate', error: error.message });
        } else {
            res.status(400).json({ message: 'Error adding candidate', error: 'Unknown error' });
        }
    }
};

export const getCandidateById = async (req: Request, res: Response) => {
    try {
        const id = parseInt(req.params.id);
        if (isNaN(id)) {
            return res.status(400).json({ error: 'Invalid ID format' });
        }
        const candidate = await findCandidateById(id);
        if (!candidate) {
            return res.status(404).json({ error: 'Candidate not found' });
        }
        res.json(candidate);
    } catch (error) {
        res.status(500).json({ error: 'Internal Server Error' });
    }
};

/**
 * Updates the interview stage of a candidate's application
 * @param req - Express request with candidate ID in params and stage data in body
 * @param res - Express response
 */
export const updateCandidateStage = async (req: Request, res: Response) => {
    try {
        // 1. Validate candidate ID
        const candidateId = parseInt(req.params.id);
        if (isNaN(candidateId)) {
            return res.status(400).json({
                error: 'Invalid request data',
                details: ['Candidate ID must be a valid integer']
            });
        }

        // 2. Validate request body data
        try {
            validateUpdateStageData(req.body);
        } catch (validationError: any) {
            return res.status(400).json({
                error: 'Invalid request data',
                details: [validationError.message]
            });
        }

        // 3. Extract data from request body
        const { applicationId, interviewStepId, notes } = req.body;

        // 4. Call service to update application stage
        const application = await updateApplicationStage(
            candidateId,
            applicationId,
            interviewStepId,
            notes
        );

        // 5. Format response according to specification
        res.status(200).json({
            message: 'Stage updated successfully',
            data: {
                application: {
                    id: application.id,
                    positionId: application.positionId,
                    candidateId: application.candidateId,
                    applicationDate: application.applicationDate,
                    currentInterviewStep: application.currentInterviewStep,
                    notes: application.notes,
                    position: {
                        id: application.position?.id,
                        title: application.position?.title
                    },
                    interviewStep: {
                        id: application.interviewStep?.id,
                        name: application.interviewStep?.name,
                        orderIndex: application.interviewStep?.orderIndex,
                        interviewType: {
                            id: application.interviewStep?.interviewType?.id,
                            name: application.interviewStep?.interviewType?.name
                        }
                    }
                }
            }
        });
    } catch (error: unknown) {
        if (error instanceof Error) {
            // Handle specific errors with appropriate HTTP status codes
            if (error.message === 'Candidate not found') {
                return res.status(404).json({ error: error.message });
            }
            if (error.message === 'Application not found or does not belong to this candidate') {
                return res.status(404).json({ error: error.message });
            }
            if (error.message === 'InterviewStep not found or does not belong to the position\'s interview flow') {
                return res.status(404).json({ error: error.message });
            }
            // Other errors (validation, etc.)
            return res.status(500).json({
                error: 'Internal server error',
                message: error.message
            });
        }
        // Unknown error
        return res.status(500).json({
            error: 'Internal server error',
            message: 'An unexpected error occurred while updating the stage'
        });
    }
};

export { addCandidate };