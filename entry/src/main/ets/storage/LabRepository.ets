import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { LabState } from '../model/LabModels';
import { encodeState } from '../service/LabStateService';

const DATABASE_NAME: string = 'linked_lab.db';
const TABLE_NAME: string = 'lab_state';
const CREATE_TABLE_SQL: string =
  'CREATE TABLE IF NOT EXISTS lab_state (id INTEGER PRIMARY KEY, payload TEXT NOT NULL, updated_at INTEGER NOT NULL)';
const SAVE_SQL: string = 'INSERT OR REPLACE INTO lab_state (id, payload, updated_at) VALUES (?, ?, ?)';
const LOAD_SQL: string = 'SELECT payload FROM lab_state WHERE id = 1';

export class LabRepository {
  private static store: relationalStore.RdbStore | null = null;

  static async initialize(context: common.UIAbilityContext): Promise<void> {
    if (LabRepository.store !== null) {
      return;
    }
    const config: relationalStore.StoreConfig = {
      name: DATABASE_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, config);
    await store.executeSql(CREATE_TABLE_SQL);
    LabRepository.store = store;
  }

  static isReady(): boolean {
    return LabRepository.store !== null;
  }

  static async loadRaw(): Promise<string> {
    if (LabRepository.store === null) {
      throw new Error('本地数据库尚未初始化');
    }
    const store: relationalStore.RdbStore = LabRepository.store;
    const resultSet: relationalStore.ResultSet = await store.querySql(LOAD_SQL);
    try {
      if (!resultSet.goToFirstRow()) {
        return '';
      }
      const index: number = resultSet.getColumnIndex('payload');
      if (index < 0) {
        return '';
      }
      return resultSet.getString(index);
    } finally {
      resultSet.close();
    }
  }

  static async save(state: LabState): Promise<void> {
    if (LabRepository.store === null) {
      throw new Error('本地数据库尚未初始化');
    }
    const args: Array<relationalStore.ValueType> = [1, encodeState(state), Date.now()];
    await LabRepository.store.executeSql(SAVE_SQL, args);
  }

  static async clear(): Promise<void> {
    if (LabRepository.store === null) {
      return;
    }
    await LabRepository.store.executeSql('DELETE FROM ' + TABLE_NAME);
  }
}
