import { Application } from '../../domain/models/Application';
import { Candidate } from '../../domain/models/Candidate';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

/**
 * Validates that an InterviewStep belongs to the same InterviewFlow as the position of an application
 * @param applicationId - Application ID
 * @param interviewStepId - InterviewStep ID to validate
 * @returns true if the InterviewStep belongs to the same InterviewFlow, false otherwise
 * @throws Error if application or interviewStep is not found
 */
export const validateInterviewStepForApplication = async (
    applicationId: number,
    interviewStepId: number
): Promise<boolean> => {
    // Get application with its position and interviewFlowId
    const application = await prisma.application.findUnique({
        where: { id: applicationId },
        include: {
            position: {
                select: {
                    interviewFlowId: true
                }
            }
        }
    });

    if (!application) {
        throw new Error('Application not found');
    }

    if (!application.position) {
        throw new Error('Position not found for application');
    }

    const positionInterviewFlowId = application.position.interviewFlowId;

    // Get interviewStep with interviewFlowId
    const interviewStepData = await prisma.interviewStep.findUnique({
        where: { id: interviewStepId },
        select: { interviewFlowId: true }
    });

    if (!interviewStepData) {
        throw new Error('InterviewStep not found');
    }

    // Compare interviewFlowIds
    return positionInterviewFlowId === interviewStepData.interviewFlowId;
};

/**
 * Updates the interview stage of an application for a candidate
 * @param candidateId - Candidate ID
 * @param applicationId - Application ID
 * @param interviewStepId - New InterviewStep ID
 * @param notes - Optional notes about the stage change
 * @returns Updated Application with relations
 * @throws Error if validation fails
 */
export const updateApplicationStage = async (
    candidateId: number,
    applicationId: number,
    interviewStepId: number,
    notes?: string
): Promise<Application> => {
    // 1. Verify candidate exists
    const candidate = await Candidate.findOne(candidateId);
    if (!candidate) {
        throw new Error('Candidate not found');
    }

    // 2. Verify application exists and belongs to candidate
    const application = await Application.findByCandidateAndId(candidateId, applicationId);
    if (!application) {
        throw new Error('Application not found or does not belong to this candidate');
    }

    // 3. Validate that InterviewStep belongs to the same InterviewFlow
    const isValid = await validateInterviewStepForApplication(applicationId, interviewStepId);
    if (!isValid) {
        throw new Error('InterviewStep not found or does not belong to the position\'s interview flow');
    }

    // 4. Update application
    application.currentInterviewStep = interviewStepId;
    if (notes !== undefined) {
        application.notes = notes;
    }

    // 5. Save the updated application
    await application.save();

    // 6. Get the updated application with all relations
    const updatedApplication = await Application.findOneWithRelations(applicationId);
    if (!updatedApplication) {
        throw new Error('Error retrieving updated application');
    }

    return updatedApplication;
};

