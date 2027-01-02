export default {
  tools: [
    {
      title: 'Threads',
      route: 'desk.threads',
      before: ['desk.backup', 'desk.versions'],
      isLoomOnly: true,
    },
  ],
  deskRoutes() {
    this.route('threads');
  },
};
