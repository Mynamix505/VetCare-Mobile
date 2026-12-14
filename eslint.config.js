// ESLint flat config: базові правила @eslint/js + стиль і складність команди VetCare (ПЗ № 15)
import js from '@eslint/js';
import globals from 'globals';

export default [
  { ignores: ['eslint.config.js', 'node_modules/**', 'coverage/**', 'build/**', '.dart_tool/**', 'web/**'] },
  js.configs.recommended,
  {
    files: ['**/*.js'],
    languageOptions: { ecmaVersion: 2024, sourceType: 'module', globals: { ...globals.node } },
    rules: {
      // ПЗ № 25: у коді застосунку лише структурований журнал (pino), console заборонено.
      'no-console': 'error',
      'no-magic-numbers': ['warn', { ignore: [0, 1, -1, 2], ignoreDefaultValues: true, enforceConst: true }],
      'max-len': ['error', { code: 100, ignoreStrings: true, ignoreTemplateLiterals: true }],
      'max-lines-per-function': ['warn', { max: 30, skipBlankLines: true, skipComments: true }],
      'max-statements': ['warn', 15],
      'prefer-const': 'error',
      'eqeqeq': ['error', 'always'],
      'curly': ['error', 'multi-line'],
      'quotes': ['error', 'single', { avoidEscape: true }],
      'semi': ['error', 'always'],
      'comma-dangle': ['error', 'always-multiline'],
      'arrow-parens': ['error', 'as-needed'],
      'object-curly-spacing': ['error', 'always'],
      'no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
    },
  },
  {
    files: ['test/**/*.js'],
    rules: { 'no-magic-numbers': 'off', 'max-lines-per-function': 'off', 'max-statements': 'off' },
  },
  {
    // Сценарії k6 (ПЗ № 24): глобальні змінні середовища k6, числа – параметри навантаження.
    files: ['load/**/*.js', 'scripts/**/*.js'],
    languageOptions: { globals: { __ENV: 'readonly', __VU: 'readonly', __ITER: 'readonly', open: 'readonly' } },
    rules: { 'no-magic-numbers': 'off' },
  },
];
