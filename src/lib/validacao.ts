// zod com mensagens de erro em português. Importe o z daqui.
import { z } from "zod";
import { ptBR } from "zod/locales";

z.config(ptBR());

export { z };
