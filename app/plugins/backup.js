export default {
  tools: [
    {
      title: 'Backup',
      route: 'desk.backup',
      before: 'desk.versions',
      isLoomOnly: true,
    },
  ],
  deskRoutes() {
    this.route('backup');
  },
};
