import { Application } from '../../domain/models/Application';
import { Candidate } from '../../domain/models/Candidate';
import { Position } from '../../domain/models/Position';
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

/**
 * Gets all candidates in process for a specific position
 * @param positionId - Position ID
 * @returns Array of candidates with fullName, currentInterviewStep, and averageScore
 * @throws Error if position not found
 */
export const getCandidatesInProcessByPosition = async (
    positionId: number
): Promise<{
    fullName: string;
    currentInterviewStep: string;
    averageScore: number;
}[]> => {
    // 1. Validate position exists
    const position = await Position.findOne(positionId);
    if (!position) {
        throw new Error('Position not found');
    }

    // 2. Get applications with relations
    // Note: currentInterviewStep is not nullable in schema, so all applications have a step
    const applications = await prisma.application.findMany({
        where: {
            positionId: positionId
        },
        include: {
            candidate: {
                select: {
                    id: true,
                    firstName: true,
                    lastName: true
                }
            },
            interviewStep: {
                select: {
                    name: true
                }
            },
            interviews: {
                select: {
                    score: true
                }
            }
        }
    });

    // 3. Process and format results
    const formattedResults = applications.map(app => {
        // Calculate average score
        const validScores = app.interviews
            .filter((i: { score: number | null }) => i.score !== null)
            .map((i: { score: number | null }) => i.score as number);
        
        const averageScore = validScores.length > 0
            ? validScores.reduce((sum: number, score: number) => sum + score, 0) / validScores.length
            : 0;
        
        return {
            fullName: `${app.candidate.firstName} ${app.candidate.lastName}`,
            currentInterviewStep: app.interviewStep.name,
            averageScore: Math.round(averageScore * 100) / 100 // Round to 2 decimals
        };
    });

    // 4. Sort by average score descending
    formattedResults.sort((a, b) => b.averageScore - a.averageScore);

    return formattedResults;
};

