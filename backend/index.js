const express = require('express');
const cors = require('cors');
const app = express();
const port = process.env.PORT || 3000;

app.use(cors());
app.use(express.json({ limit: '1mb' }));
app.get('/', (_req, res) => res.json({
  status: 'ok',
  service: 'GPT-AI Android API',
  routes: Array.from({ length: 15 }, (_, i) => '/chat/v' + (i + 1))
}));

for (let i = 1; i <= 15; i++) {
  app.use('/chat/v' + i, require('./scrapers/v' + i));
}

app.listen(port, '0.0.0.0', () => {
  console.log('GPT-AI backend listening on port ' + port);
});
