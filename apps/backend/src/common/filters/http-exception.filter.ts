import { ExceptionFilter, Catch, ArgumentsHost, HttpException, HttpStatus } from '@nestjs/common';
import { Request, Response } from 'express';

@Catch()
export class HttpExceptionFilter implements ExceptionFilter {
  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();

    const status =
      exception instanceof HttpException ? exception.getStatus() : HttpStatus.INTERNAL_SERVER_ERROR;

    const message =
      exception instanceof HttpException
        ? (exception.getResponse() as { message?: string } | string)
        : 'Internal server error';

    const errorMessage =
      typeof message === 'string'
        ? message
        : (message as { message?: string }).message ?? 'Internal server error';

    response.status(status).json({
      success: false,
      error: {
        code: status.toString(),
        message: errorMessage,
      },
      path: request.url,
      timestamp: new Date().toISOString(),
    });
  }
}
