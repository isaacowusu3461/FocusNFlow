module.exports = {
  root: true,
  env: {
    es2022: true,
    node: true,
  },
  extends: [
    "eslint:recommended",
    "google",
  ],
  parserOptions: {
    ecmaVersion: "latest",
  },
  rules: {
    "max-len": ["error", {code: 100}],
    "require-jsdoc": "off",
    "valid-jsdoc": "off",
    "object-curly-spacing": ["error", "never"],
    "quotes": ["error", "double"],
  },
  ignorePatterns: [
    "node_modules/",
    "coverage/",
  ],
};
