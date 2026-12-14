import { TurboModuleRegistry, type CodegenTypes, type TurboModule } from 'react-native';

type Opened = { messageId: string | null; url: string | null; data: string };
type Failed = { code: string; event: string | null; reason: string | null };

/** What the two native SDKs are called through. `properties` and `data` are JSON. */
export interface Spec extends TurboModule {
  initialize(appKey: string, clearsBadge: boolean): void;
  login(userId: string, signature: string | null, email: string | null): void;
  logout(): void;
  identify(firstName: string | null, lastName: string | null, properties: string): void;
  track(name: string, properties: string, value: number | null): void;
  requestPermission(): Promise<boolean>;
  /** Off, a tap waits. */
  listen(on: boolean): void;

  readonly onOpened: CodegenTypes.EventEmitter<Opened>;
  readonly onError: CodegenTypes.EventEmitter<Failed>;
}

export default TurboModuleRegistry.get<Spec>('NexmailPush');
