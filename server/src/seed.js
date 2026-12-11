const { createUser, findByUsername } = require('./services/users');

const demos = [
  { username: 'alice', displayName: 'Alice', password: '1234' },
  { username: 'bob', displayName: 'Bob', password: '1234' },
  { username: 'carol', displayName: 'Carol', password: '1234' },
];

for (const demo of demos) {
  if (findByUsername(demo.username)) {
    console.log(`skip existing: ${demo.username}`);
    continue;
  }
  createUser(demo);
  console.log(`created: ${demo.username} / ${demo.password}`);
}

console.log('seed done');
