
import { createBackendModule } from '@backstage/backend-plugin-api';
import { scaffolderActionsExtensionPoint } from '@backstage/plugin-scaffolder-node';

import { createGkeClusterAction } from '../actions/createGkeCluster';

export const scaffolderGkeModule = createBackendModule({
  pluginId: 'scaffolder',
  moduleId: 'gke-cluster-action',

  register(env) {
    env.registerInit({
      deps: {
        scaffolder: scaffolderActionsExtensionPoint,
      },

      async init({ scaffolder }) {
        scaffolder.addActions(createGkeClusterAction);
      },
    });
  },
});
