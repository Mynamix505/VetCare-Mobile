import { DataTypes } from 'sequelize';
import { LIMITS } from '../config/limits.js';

export const ROLES = Object.freeze(['owner', 'vet', 'admin']);

// Моделі релізу 2.0: користувачі з ролями (RBAC) і тварини власника.
// Індекс pets(owner_id, created_at) прискорює головний запит застосунку «мої тварини» (ПЗ № 31).
export function defineModels(sequelize) {
  const User = sequelize.define('User', {
    id: { type: DataTypes.INTEGER, autoIncrement: true, primaryKey: true },
    email: { type: DataTypes.STRING(LIMITS.EMAIL), allowNull: false, unique: true },
    passwordHash: { type: DataTypes.STRING(LIMITS.PASSWORD_HASH), allowNull: false, field: 'password_hash' },
    role: { type: DataTypes.ENUM(...ROLES), allowNull: false, defaultValue: 'owner' },
  }, { tableName: 'users', underscored: true });

  const Pet = sequelize.define('Pet', {
    id: { type: DataTypes.INTEGER, autoIncrement: true, primaryKey: true },
    ownerId: { type: DataTypes.INTEGER, allowNull: false, field: 'owner_id' },
    name: { type: DataTypes.STRING(LIMITS.PET_NAME), allowNull: false },
    species: { type: DataTypes.STRING(LIMITS.PET_SPECIES), allowNull: false },
    breed: { type: DataTypes.STRING(LIMITS.PET_BREED), allowNull: true },
  }, {
    tableName: 'pets',
    underscored: true,
    indexes: [{ name: 'pets_owner_id_created_at_idx', fields: ['owner_id', 'created_at'] }],
  });

  User.hasMany(Pet, { foreignKey: 'ownerId' });
  Pet.belongsTo(User, { foreignKey: 'ownerId' });
  return { User, Pet };
}
