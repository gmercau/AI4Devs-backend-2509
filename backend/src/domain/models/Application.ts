import { PrismaClient } from '@prisma/client';
import { Interview } from './Interview';

const prisma = new PrismaClient();

export class Application {
    id?: number;
    positionId: number;
    candidateId: number;
    applicationDate: Date;
    currentInterviewStep: number;
    notes?: string;
    interviews: Interview[]; // Added this line
    position?: any; // For relations
    interviewStep?: any; // For relations

    constructor(data: any) {
        this.id = data.id;
        this.positionId = data.positionId;
        this.candidateId = data.candidateId;
        this.applicationDate = new Date(data.applicationDate);
        this.currentInterviewStep = data.currentInterviewStep;
        this.notes = data.notes;
        this.interviews = data.interviews || []; // Added this line
        this.position = data.position;
        this.interviewStep = data.interviewStep;
    }

    async save() {
        const applicationData: any = {
            positionId: this.positionId,
            candidateId: this.candidateId,
            applicationDate: this.applicationDate,
            currentInterviewStep: this.currentInterviewStep,
            notes: this.notes,
        };

        if (this.id) {
            return await prisma.application.update({
                where: { id: this.id },
                data: applicationData,
            });
        } else {
            return await prisma.application.create({
                data: applicationData,
            });
        }
    }

    static async findOne(id: number): Promise<Application | null> {
        const data = await prisma.application.findUnique({
            where: { id: id },
        });
        if (!data) return null;
        return new Application(data);
    }

    /**
     * Finds an application by ID with all necessary relations for stage update response
     * Includes position (with title) and interviewStep (with name, orderIndex, and interviewType with name)
     * @param id - Application ID
     * @returns Application with relations or null if not found
     */
    static async findOneWithRelations(id: number): Promise<Application | null> {
        const data = await prisma.application.findUnique({
            where: { id: id },
            include: {
                position: {
                    select: {
                        id: true,
                        title: true,
                        interviewFlowId: true
                    }
                },
                interviewStep: {
                    select: {
                        id: true,
                        name: true,
                        orderIndex: true,
                        interviewFlowId: true,
                        interviewType: {
                            select: {
                                id: true,
                                name: true
                            }
                        }
                    }
                }
            }
        });
        if (!data) return null;
        return new Application(data);
    }

    /**
     * Finds an application by candidate ID and application ID to validate ownership
     * @param candidateId - Candidate ID
     * @param applicationId - Application ID
     * @returns Application or null if not found or doesn't belong to the candidate
     */
    static async findByCandidateAndId(candidateId: number, applicationId: number): Promise<Application | null> {
        const data = await prisma.application.findFirst({
            where: {
                id: applicationId,
                candidateId: candidateId
            },
            include: {
                position: {
                    select: {
                        id: true,
                        title: true,
                        interviewFlowId: true
                    }
                }
            }
        });
        if (!data) return null;
        return new Application(data);
    }
}
