import UseWithAi from '../components/desk/use-with-ai.gjs';

export default {
  tools: [{ title: 'Git & AI', route: 'desk.git', before: 'desk.addresses' }],
  titles: {
    'desk.claude': 'Claude',
    'desk.chatgpt': 'ChatGPT',
  },
  tabs: {
    'desk.claude': 'desk.git',
    'desk.chatgpt': 'desk.git',
  },
  index: [UseWithAi],
  deskRoutes() {
    this.route('git');
    this.route('claude');
    this.route('chatgpt');
  },
};
