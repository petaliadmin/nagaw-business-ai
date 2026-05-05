import { WinstonModuleOptions } from 'nest-winston';
import * as winston from 'winston';

export const winstonConfig: WinstonModuleOptions = {
  transports: [
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.timestamp(),
        winston.format.errors({ stack: true }),
        process.env['NODE_ENV'] === 'production'
          ? winston.format.json()
          : winston.format.combine(
              winston.format.colorize(),
              winston.format.printf(({ level, message, timestamp, context, trace }) => {
                return `${String(timestamp)} [${String(context ?? 'App')}] ${level}: ${String(message)}${trace ? `\n${String(trace)}` : ''}`;
              }),
            ),
      ),
    }),
  ],
};
