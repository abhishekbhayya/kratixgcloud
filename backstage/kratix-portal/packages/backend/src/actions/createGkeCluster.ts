
import { createTemplateAction } from '@backstage/plugin-scaffolder-node';
import { KubeConfig, CustomObjectsApi } from '@kubernetes/client-node';
import { execFile, spawn, ChildProcess } from 'node:child_process';

const NAMESPACE = 'default';
const POLL_INTERVAL_MS = 5000;
const TIMEOUT_MS = 60 * 60 * 1000;

function kubectl(args: string[]): Promise<string> {
  return new Promise((resolve, reject) => {
    execFile(
      'kubectl',
      args,
      { windowsHide: true, maxBuffer: 10 * 1024 * 1024 },
      (error, stdout, stderr) => {
        if (error) {
          reject(
            new Error(stderr?.trim() || error.message),
          );
          return;
        }
        resolve(stdout);
      },
    );
  });
}

function sleep(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}

export const createGkeClusterAction = createTemplateAction({
  id: 'kubernetes:create-gke-cluster',
  description: 'Creates a GKECluster and streams Terraform logs',

  schema: {
    input: {
      clusterName: z => z.string().min(1).max(24),
      clusterType: z => z.enum(['zonal', 'regional']),
      region: z => z.string(),
      zone: z => z.string().optional(),
      machineType: z => z.enum(['e2-medium', 'e2-standard-2']),
      nodeCount: z => z.number().int().min(1).max(3),
    },
    output: {
      clusterName: z => z.string(),
      namespace: z => z.string(),
    },
  },

  async handler(ctx) {
    const {
      clusterName,
      clusterType,
      region,
      zone,
      machineType,
      nodeCount,
    } = ctx.input;

    if (clusterType === 'zonal' && !zone) {
      throw new Error('A GCP zone is required for a zonal cluster.');
    }

    const kc = new KubeConfig();
    kc.loadFromDefault();

    const api = kc.makeApiClient(CustomObjectsApi);

    let logProcess: ChildProcess | undefined;
    let logStarted = false;
    let pendingLine = '';

    const startLogStreaming = (podName: string) => {
      if (logStarted) return;

      logStarted = true;

      ctx.logger.info(`Found Kratix workflow pod: ${podName}`);
      ctx.logger.info('Connecting to Terraform logs...');

      logProcess = spawn(
        'kubectl',
        [
          'logs',
          '--follow',
          podName,
          '-n',
          NAMESPACE,
          '-c',
          'provision-gke',
          '--timestamps',
        ],
        {
          windowsHide: true,
          stdio: ['ignore', 'pipe', 'pipe'],
        },
      );

      logProcess.stdout?.on('data', chunk => {
        pendingLine += chunk.toString();

        const lines = pendingLine.split(/\r?\n/);
        pendingLine = lines.pop() ?? '';

        for (const line of lines) {
          if (line.trim()) {
            ctx.logger.info(`[Terraform] ${line}`);
          }
        }
      });

      logProcess.stderr?.on('data', chunk => {
        const message = chunk.toString().trim();
        if (message) {
          ctx.logger.warn(`[Terraform log stream] ${message}`);
        }
      });

      logProcess.on('error', error => {
        ctx.logger.error(
          `Could not start kubectl log streaming: ${error.message}`,
        );
      });

      logProcess.on('close', code => {
        if (pendingLine.trim()) {
          ctx.logger.info(`[Terraform] ${pendingLine}`);
          pendingLine = '';
        }

        ctx.logger.info(
          `Terraform log stream ended (exit code: ${code}).`,
        );
      });
    };

    const stopLogStreaming = () => {
      if (logProcess && !logProcess.killed) {
        logProcess.kill();
      }
    };

    try {
      ctx.logger.info(
        `Submitting GKE cluster request: ${clusterName}`,
      );

      const resource = {
        apiVersion: 'gke.kratixgcloud.io/v1alpha1',
        kind: 'GKECluster',
        metadata: {
          name: clusterName,
          namespace: NAMESPACE,
        },
        spec: {
          clusterType,
          region,
          ...(clusterType === 'zonal' ? { zone } : {}),
          machineType,
          nodeCount,
        },
      };

      await api.createNamespacedCustomObject({
        group: 'gke.kratixgcloud.io',
        version: 'v1alpha1',
        namespace: NAMESPACE,
        plural: 'gkeclusters',
        body: resource,
      });

      ctx.output('clusterName', clusterName);
      ctx.output('namespace', NAMESPACE);

      ctx.logger.info(
        'Request accepted by Kubernetes. Waiting for Kratix...',
      );

      const deadline = Date.now() + TIMEOUT_MS;
      let workflowPodFound = false;

      while (Date.now() < deadline) {
        // Find the Kratix configure workflow pod.
        if (!workflowPodFound) {
          try {
            const podOutput = await kubectl([
              'get',
              'pods',
              '-n',
              NAMESPACE,
              '-l',
              `kratix.io/resource-name=${clusterName},kratix.io/pipeline-name=provision-gke`,
              '-o',
              'json',
            ]);

            const podList = JSON.parse(podOutput);

            for (const pod of podList.items ?? []) {
              const containerStatus =
                pod.status?.initContainerStatuses?.find(
                  (item: any) => item.name === 'provision-gke',
                );

              const running = Boolean(
                containerStatus?.state?.running,
              );

              const terminated = Boolean(
                containerStatus?.state?.terminated,
              );

              if (running || terminated) {
                startLogStreaming(pod.metadata.name);
                workflowPodFound = true;
                break;
              }
            }
          } catch (error) {
            ctx.logger.warn(
              `Waiting for workflow pod: ${String(error)}`,
            );
          }
        }

        // Read the actual Kratix custom resource status.
        const resourceOutput = await kubectl([
          'get',
          'gkecluster',
          clusterName,
          '-n',
          NAMESPACE,
          '-o',
          'json',
        ]);

        const currentResource = JSON.parse(resourceOutput);
        const conditions = currentResource.status?.conditions ?? [];

        const ready = conditions.find(
          (condition: any) => condition.type === 'Ready',
        );

        const configure = conditions.find(
          (condition: any) =>
            condition.type === 'ConfigureWorkflowCompleted',
        );

        const stalled = conditions.find(
          (condition: any) => condition.type === 'Stalled',
        );

        const pipelines =
          currentResource.status?.kratix?.workflows?.configure
            ?.pipelines ?? [];

        const failedPipeline = pipelines.find(
          (pipeline: any) => pipeline.phase === 'Failed',
        );

        if (
          stalled?.status === 'True' ||
          failedPipeline ||
          (
            configure?.status === 'False' &&
            /failed/i.test(configure.reason ?? '')
          )
        ) {
          throw new Error(
            stalled?.message ||
            failedPipeline?.message ||
            configure?.message ||
            ready?.message ||
            'Kratix provisioning workflow failed.',
          );
        }

        if (
          ready?.status === 'True' &&
          configure?.status === 'True'
        ) {
          // Allow the final Terraform log lines to arrive.
          await sleep(1500);

          ctx.logger.info(
            `GKE cluster ${clusterName} is ready. Provisioning completed successfully!`,
          );

          return;
        }

        await sleep(POLL_INTERVAL_MS);
      }

      throw new Error(
        `Timed out after ${TIMEOUT_MS / 60000} minutes waiting for ${clusterName}. Check the Kratix workflow pod and resource status.`,
      );
    } catch (error) {
      ctx.logger.error(
        `GKE cluster provisioning failed: ${
          error instanceof Error ? error.message : String(error)
        }`,
      );
      throw error;
    } finally {
      stopLogStreaming();
    }
  },
});
