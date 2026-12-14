const PAGE_SIZE = 50;
const PUBLIC_FIELDS = ['id', 'ownerId', 'name', 'species', 'breed', 'createdAt'];

// Доступ до даних лише через параметризовані запити Sequelize – захист від SQL-ін’єкцій.
export function createPetRepository({ Pet }) {
  return {
    listByOwner(ownerId) {
      return Pet.findAll({
        where: { ownerId }, attributes: PUBLIC_FIELDS,
        order: [['createdAt', 'DESC']], limit: PAGE_SIZE, raw: true,
      });
    },
    async create(ownerId, data) {
      const pet = await Pet.create({ ...data, ownerId });
      return Object.fromEntries(PUBLIC_FIELDS.map(key => [key, pet.get(key)]));
    },
  };
}

export function createUserRepository({ User }) {
  return {
    findByEmail: email => User.findOne({ where: { email }, raw: true }),
    listUsers: () => User.findAll({ attributes: ['id', 'email', 'role', 'createdAt'], limit: PAGE_SIZE, raw: true }),
  };
}
