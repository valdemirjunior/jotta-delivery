
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "profiles": {
                  Row: {
                    "atualizado_em": string,"criado_em": string,"email": string | null,"id": string,"nome": string | null,"telefone": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"criado_em"?: string,"email"?: string | null,"id": string,"nome"?: string | null,"telefone"?: string | null
                  }
                  Update: {
                    "atualizado_em"?: string,"criado_em"?: string,"email"?: string | null,"id"?: string,"nome"?: string | null,"telefone"?: string | null
                  }
                  Relationships: [
                    
                  ]
                },"segments": {
                  Row: {
                    "ativo": boolean,"codigo": Database["public"]['Enums']["segmento"],"modulos": NonNullable<Json>,"nome": string
                  }
                  ComputedFields: never
                  Insert: {
                    "ativo"?: boolean,"codigo": Database["public"]['Enums']["segmento"],"modulos"?: NonNullable<Json>,"nome": string
                  }
                  Update: {
                    "ativo"?: boolean,"codigo"?: Database["public"]['Enums']["segmento"],"modulos"?: NonNullable<Json>,"nome"?: string
                  }
                  Relationships: [
                    
                  ]
                },"settings": {
                  Row: {
                    "atualizado_em": string,"id": boolean,"taxa_conveniencia_cents": number
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"id"?: boolean,"taxa_conveniencia_cents"?: number
                  }
                  Update: {
                    "atualizado_em"?: string,"id"?: boolean,"taxa_conveniencia_cents"?: number
                  }
                  Relationships: [
                    
                  ]
                },"store_settings": {
                  Row: {
                    "aceita_cartao": boolean,"aceita_na_loja": boolean,"aceita_pix": boolean,"atualizado_em": string,"aviso_atendimento": boolean,"aviso_push": boolean,"aviso_som": boolean,"busca_foto_automatica": boolean,"entrega_ativa": boolean,"entrega_gratis_acima_cents": number,"horario": NonNullable<Json>,"margem_estoque": number,"parcelas_max": number,"pedido_minimo_cents": number,"retirada_ativa": boolean,"store_id": string,"sync_intervalo_min": number,"taxa_cartao_paga_por": Database["public"]['Enums']["quem_paga_taxa_cartao"],"taxa_entrega_cents": number,"taxa_entrega_modo": Database["public"]['Enums']["taxa_entrega_modo"],"taxa_por_bairro": NonNullable<Json>
                  }
                  ComputedFields: never
                  Insert: {
                    "aceita_cartao"?: boolean,"aceita_na_loja"?: boolean,"aceita_pix"?: boolean,"atualizado_em"?: string,"aviso_atendimento"?: boolean,"aviso_push"?: boolean,"aviso_som"?: boolean,"busca_foto_automatica"?: boolean,"entrega_ativa"?: boolean,"entrega_gratis_acima_cents"?: number,"horario"?: NonNullable<Json>,"margem_estoque"?: number,"parcelas_max"?: number,"pedido_minimo_cents"?: number,"retirada_ativa"?: boolean,"store_id": string,"sync_intervalo_min"?: number,"taxa_cartao_paga_por"?: Database["public"]['Enums']["quem_paga_taxa_cartao"],"taxa_entrega_cents"?: number,"taxa_entrega_modo"?: Database["public"]['Enums']["taxa_entrega_modo"],"taxa_por_bairro"?: NonNullable<Json>
                  }
                  Update: {
                    "aceita_cartao"?: boolean,"aceita_na_loja"?: boolean,"aceita_pix"?: boolean,"atualizado_em"?: string,"aviso_atendimento"?: boolean,"aviso_push"?: boolean,"aviso_som"?: boolean,"busca_foto_automatica"?: boolean,"entrega_ativa"?: boolean,"entrega_gratis_acima_cents"?: number,"horario"?: NonNullable<Json>,"margem_estoque"?: number,"parcelas_max"?: number,"pedido_minimo_cents"?: number,"retirada_ativa"?: boolean,"store_id"?: string,"sync_intervalo_min"?: number,"taxa_cartao_paga_por"?: Database["public"]['Enums']["quem_paga_taxa_cartao"],"taxa_entrega_cents"?: number,"taxa_entrega_modo"?: Database["public"]['Enums']["taxa_entrega_modo"],"taxa_por_bairro"?: NonNullable<Json>
                  }
                  Relationships: [
                    {
      foreignKeyName: "store_settings_store_id_fkey"
      columns: ["store_id"]
isOneToOne: true
      referencedRelation: "stores"
      referencedColumns: ["id"]
    }
                  ]
                },"stores": {
                  Row: {
                    "atualizado_em": string,"cnpj": string | null,"criado_em": string,"delivery_aberto": boolean,"endereco": string | null,"id": string,"location": unknown,"logo_url": string | null,"nome_fantasia": string,"payment_account_id": string | null,"razao_social": string | null,"segment": Database["public"]['Enums']["segmento"],"slug": string,"status": Database["public"]['Enums']["status_loja"],"whatsapp": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"cnpj"?: string | null,"criado_em"?: string,"delivery_aberto"?: boolean,"endereco"?: string | null,"id"?: string,"location"?: unknown,"logo_url"?: string | null,"nome_fantasia": string,"payment_account_id"?: string | null,"razao_social"?: string | null,"segment"?: Database["public"]['Enums']["segmento"],"slug": string,"status"?: Database["public"]['Enums']["status_loja"],"whatsapp"?: string | null
                  }
                  Update: {
                    "atualizado_em"?: string,"cnpj"?: string | null,"criado_em"?: string,"delivery_aberto"?: boolean,"endereco"?: string | null,"id"?: string,"location"?: unknown,"logo_url"?: string | null,"nome_fantasia"?: string,"payment_account_id"?: string | null,"razao_social"?: string | null,"segment"?: Database["public"]['Enums']["segmento"],"slug"?: string,"status"?: Database["public"]['Enums']["status_loja"],"whatsapp"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "stores_segment_fkey"
      columns: ["segment"]
isOneToOne: false
      referencedRelation: "segments"
      referencedColumns: ["codigo"]
    }
                  ]
                },"user_roles": {
                  Row: {
                    "criado_em": string,"id": string,"papel": Database["public"]['Enums']["papel"],"store_id": string | null,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"id"?: string,"papel": Database["public"]['Enums']["papel"],"store_id"?: string | null,"user_id": string
                  }
                  Update: {
                    "criado_em"?: string,"id"?: string,"papel"?: Database["public"]['Enums']["papel"],"store_id"?: string | null,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "user_roles_store_id_fkey"
      columns: ["store_id"]
isOneToOne: false
      referencedRelation: "stores"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "eh_admin":
{ Args: Record<PropertyKey, never>; Returns: boolean
                           },
"eh_dono_da_loja":
{ Args: { "loja": string }; Returns: boolean
                           },
"trabalha_na_loja":
{ Args: { "loja": string }; Returns: boolean
                           }
          }
          Enums: {
            "papel": "admin"|"dono"|"equipe","quem_paga_taxa_cartao": "loja"|"cliente","segmento": "racao_pet","status_loja": "ativa"|"suspensa"|"cancelada","taxa_entrega_modo": "fixa"|"bairro"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "papel": ["admin", "dono", "equipe"],"quem_paga_taxa_cartao": ["loja", "cliente"],"segmento": ["racao_pet"],"status_loja": ["ativa", "suspensa", "cancelada"],"taxa_entrega_modo": ["fixa", "bairro"]
          }
        }
} as const
