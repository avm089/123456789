function estimateTokens(input) {
  if (!input) return 0;
  if (typeof input === 'string') return Math.ceil(input.length / 4);
  if (Array.isArray(input)) return input.reduce((sum, item) => sum + estimateTokens(item), 0);
  if (typeof input === 'object') {
    let text = '';
    if (typeof input.content === 'string') text += input.content;
    else if (Array.isArray(input.content)) text += input.content.map(p => typeof p === 'string' ? p : p.text || '').join('');
    else if (Array.isArray(input.parts)) text += input.parts.map(p => typeof p === 'string' ? p : p.text || '').join('');
    if (input.role) text += input.role;
    return Math.ceil((text.length + 10) / 4);
  }
  return 0;
}
function trimConversationHistory(messages, options = {}) {
  if (!Array.isArray(messages)) return [];
  const { maxMessages = 10, maxTokens = 3000 } = options;
  const system = messages.filter(m => m && (m.role === 'system' || m.role === 'developer'));
  let turns = messages.filter(m => !m || (m.role !== 'system' && m.role !== 'developer'));
  turns = turns.slice(-maxMessages);
  while (turns.length > 1 && estimateTokens(system) + estimateTokens(turns) > maxTokens) turns.shift();
  return [...system, ...turns];
}
module.exports = { estimateTokens, trimConversationHistory };
