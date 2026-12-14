import { Sequelize } from 'sequelize';

export function createDatabase(url, { poolMax, statementTimeoutMs } = {}) {
  return new Sequelize(url, {
    dialect: 'postgres',
    logging: false,
    pool: { max: poolMax, min: 0, acquire: statementTimeoutMs, idle: 10000 },
    dialectOptions: {
      connectionTimeoutMillis: statementTimeoutMs,
      statement_timeout: statementTimeoutMs,
    },
    retry: { max: 0 },
  });
}
