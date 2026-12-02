/**
 * Elytra API Specification & Release Bundle Generator
 * Generates OpenAPI 3.0.3 specification (JSON & YAML) and packages API documentation.
 * Zero external dependencies (uses standard Node.js libraries).
 */

const fs = require('fs');
const path = require('path');

const ROOT_DIR = path.resolve(__dirname, '../../');
const OUTPUT_DIR = path.join(ROOT_DIR, 'dist', 'api');
const DOCS_DIR = path.join(ROOT_DIR, 'docs');

const SUPABASE_URL = "https://iwmnkygicqfesvbilmrw.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_Yq36-CAINDVt4-IVHjpaiw_DaPXFOGk";

const openApiSpec = {
  openapi: "3.0.3",
  info: {
    title: "Elytra Nutrition & Recipe Assistant API",
    version: "1.2.0",
    description: "Tài liệu API chính thức của hệ thống Elytra: Xác thực, Tính toán dinh dưỡng, Gợi ý món ăn thông minh, Chat AI Gemini, Nhật ký bữa ăn, Cộng đồng và Admin.",
    contact: {
      name: "Elytra Engineering Team",
      url: "https://github.com/Elytra-Project/Elytra"
    }
  },
  servers: [
    {
      url: SUPABASE_URL,
      description: "Elytra Supabase Production"
    }
  ],
  tags: [
    { name: "Auth", description: "Đăng nhập / đăng ký lấy access_token" },
    { name: "Edge Functions", description: "API xử lý nghiệp vụ & AI" },
    { name: "RPC - Tìm kiếm & Dinh dưỡng", description: "Hàm tra cứu món, nguyên liệu, ngân sách calo" },
    { name: "RPC - Cộng đồng", description: "Đóng góp & xem công thức cộng đồng" },
    { name: "Admin", description: "Kiểm duyệt công thức & quản lý nguyên liệu (cần quyền public.admins)" }
  ],
  components: {
    securitySchemes: {
      BearerAuth: {
        type: "http",
        scheme: "bearer",
        bearerFormat: "JWT",
        description: "User JWT lấy sau khi đăng nhập Supabase Auth"
      },
      ApiKeyAuth: {
        type: "apiKey",
        in: "header",
        name: "apikey",
        description: "Supabase Publishable Key"
      }
    },
    schemas: {
      ErrorResponse: {
        type: "object",
        properties: {
          error: {
            type: "object",
            properties: {
              code: { type: "string", example: "VALIDATION_ERROR" },
              message: { type: "string", example: "Tuổi phải nằm trong khoảng cho phép" },
              field: { type: "string", example: "age" }
            },
            required: ["code", "message"]
          }
        }
      },
      MacroNutrients: {
        type: "object",
        properties: {
          protein_g: { type: "number", example: 130.0 },
          fat_g: { type: "number", example: 55.3 },
          carbs_g: { type: "number", example: 243.4 },
          fiber_g: { type: "number", example: 27.9 },
          water_ml: { type: "number", example: 2275 }
        }
      },
      RecipeCandidate: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          title: { type: "string", example: "Bún riêu cua đồng" },
          slug: { type: "string", example: "cach-nau-bun-rieu-cua-dong-thom-ngon-dam-da" },
          category: { type: "string", example: "mon_an_sang" },
          image_url: { type: "string", nullable: true },
          servings: { type: "integer", example: 4 },
          prep_time_minutes: { type: "integer", example: 20 },
          cook_time_minutes: { type: "integer", example: 35 },
          calories_per_serving: { type: "number", example: 441.8 },
          protein_g_per_serving: { type: "number", example: 43.2 },
          fat_g_per_serving: { type: "number", example: 21.0 },
          carbs_g_per_serving: { type: "number", example: 19.8 },
          score: { type: "number", example: 0.88 },
          match_reason: { type: "string", example: "Rất chuẩn calo (lệch 8 kcal) và dồi dào chất đạm (43g)" },
          decision_probability: { type: "number", nullable: true, example: 0.62, description: "Xác suất mô hình quyết định chọn món này; null khi decision_mode = sql" }
        }
      },
      RecommendAIRequest: {
        type: "object",
        properties: {
          session_id: { type: "string", format: "uuid", description: "ID phiên chat (để trống nếu bắt đầu phiên mới)" },
          intent: { type: "string", enum: ["recommend", "how_to_cook", "nutrition"], description: "Gửi khi bấm chip; bỏ trống mà có message thì server tự phân loại" },
          recipe_id: { type: "string", format: "uuid", description: "Bắt buộc khi intent là how_to_cook / nutrition" },
          message: { type: "string", maxLength: 500, example: "Trưa nay ăn gì để tăng cơ?", description: "Câu người dùng gõ" },
          meal_type: { type: "string", enum: ["breakfast", "lunch", "dinner", "snack"], default: "lunch" },
          target_calories: { type: "number", example: 650, description: "Calo mục tiêu cho bữa ăn" },
          rejected_recipe_ids: {
            type: "array",
            items: { type: "string", format: "uuid" },
            description: "Danh sách món bị từ chối trong phiên chat để lọc bỏ (tối đa 50)"
          },
          accepted_recipe_id: { type: "string", format: "uuid", description: "Ăn món này: ghi nhật ký qua log_meal, trả status = logged" },
          servings: { type: "number", default: 1 },
          client_request_id: { type: "string", format: "uuid", description: "Chống ghi trùng khi retry" }
        }
      },
      RecommendAIResponse: {
        type: "object",
        properties: {
          session_id: { type: "string", format: "uuid" },
          message: { type: "string", description: "Lời khuyên từ Trợ lý Dinh dưỡng AI hoặc Fallback template" },
          suggested_recipes: {
            type: "array",
            items: { $ref: "#/components/schemas/RecipeCandidate" }
          },
          rejected_recipe_ids: {
            type: "array",
            items: { type: "string", format: "uuid" }
          },
          fallback: { type: "boolean", description: "true nếu Gemini API gặp sự cố và phản hồi tự động kích hoạt" },
          decision_mode: { type: "string", enum: ["model", "sql"], nullable: true, description: "model = Gemini Decision 1 xếp hạng; sql = giữ thứ tự điểm SQL" },
          intent: { type: "string", enum: ["recommend", "how_to_cook", "nutrition", "out_of_scope", "accept"] },
          status: { type: "string", enum: ["ok", "low", "capped", "goal_reached", "logged", "answered", "out_of_scope"], description: "Gợi ý: trạng thái ngân sách calo bữa; logged: Ăn món này; answered: hỏi cách nấu/dinh dưỡng" },
          recipe: { type: "object", nullable: true, description: "Khi how_to_cook/nutrition: món + instructions, ingredients, số liệu dinh dưỡng, allergens (từ DB)" },
          logged: { type: "object", nullable: true, description: "Khi Ăn món này: MealLogItem đã ghi" },
          budget: { type: "object", nullable: true, description: "meal_calorie_budget: status, target_kcal, base_kcal, remaining_kcal, daily_kcal" }
        }
      },
      SearchRecipesResponse: {
        type: "object",
        properties: {
          data: {
            type: "array",
            items: {
              type: "object",
              properties: {
                id: { type: "string", format: "uuid" },
                slug: { type: "string" },
                title: { type: "string" },
                category: { type: "string" },
                calories_per_serving: { type: "number" },
                total_count: { type: "integer", description: "Tổng số bản ghi thỏa mãn bộ lọc (cho phân trang)" }
              }
            }
          }
        }
      }
    }
  },
  security: [
    { ApiKeyAuth: [], BearerAuth: [] }
  ],
  paths: {
    "/auth/v1/token": {
      post: {
        tags: ["Auth"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Đăng nhập lấy access_token (JWT)",
        description: "Trả về access_token (JWT dùng cho BearerAuth), refresh_token và thông tin user.",
        parameters: [
          {
            name: "grant_type",
            in: "query",
            required: true,
            schema: { type: "string", default: "password", enum: ["password"] },
            description: "Kiểu cấp token (password)"
          }
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["email", "password"],
                properties: {
                  email: { type: "string", format: "email", example: "user@example.com" },
                  password: { type: "string", format: "password", example: "********" }
                }
              }
            }
          }
        },
        responses: {
          "200": {
            description: "Đăng nhập thành công, trả về access_token (JWT dùng cho BearerAuth)",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    access_token: { type: "string" },
                    token_type: { type: "string", example: "bearer" },
                    expires_in: { type: "integer" },
                    refresh_token: { type: "string" },
                    user: { type: "object" }
                  }
                }
              }
            }
          },
          "400": { description: "Sai email hoặc mật khẩu" }
        }
      }
    },
    "/auth/v1/signup": {
      post: {
        tags: ["Auth"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Đăng ký tài khoản Elytra mới",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["email", "password"],
                properties: {
                  email: { type: "string", format: "email", example: "newuser@example.com" },
                  password: { type: "string", format: "password", minLength: 6 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Đăng ký thành công" },
          "400": { description: "Email không hợp lệ hoặc mật khẩu quá ngắn" },
          "422": { description: "Email đã được đăng ký" }
        }
      }
    },
    "/functions/v1/calculate-bmr-tdee": {
      post: {
        tags: ["Edge Functions"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Ước tính chỉ số BMR, TDEE và mục tiêu Calo/Macros",
        description: "Hỗ trợ onboarding hoặc cập nhật thể trạng người dùng. Gửi kèm BearerAuth nếu save_to_profile = true.",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["gender", "age", "height_cm", "weight_kg", "activity_level", "goal"],
                properties: {
                  gender: { type: "string", enum: ["male", "female", "other"] },
                  age: { type: "integer", minimum: 18, maximum: 80 },
                  height_cm: { type: "number", minimum: 120, maximum: 220 },
                  weight_kg: { type: "number", minimum: 30, maximum: 200 },
                  activity_level: { type: "string", enum: ["sedentary", "light", "moderate", "active", "very_active"] },
                  goal: { type: "string", enum: ["lose_weight", "maintain", "gain_weight"] },
                  save_to_profile: { type: "boolean", default: false }
                }
              }
            }
          }
        },
        responses: {
          "200": {
            description: "Tính toán thành công",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    saved: { type: "boolean" },
                    data: {
                      type: "object",
                      properties: {
                        bmi: { type: "number" },
                        bmr: { type: "number" },
                        tdee: { type: "number" },
                        target_calories: { type: "number" },
                        macros: { $ref: "#/components/schemas/MacroNutrients" }
                      }
                    }
                  }
                }
              }
            }
          },
          "400": { $ref: "#/components/schemas/ErrorResponse" }
        }
      }
    },
    "/functions/v1/recommend-ai": {
      post: {
        tags: ["Edge Functions"],
        summary: "Gợi ý món ăn thông minh & Chat AI với Gemini API (Sprint 6)",
        description: "Lọc dị ứng người dùng, cân đối calo bữa ăn, tự động đổi món khi bị từ chối và hỗ trợ fallback.",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/RecommendAIRequest" }
            }
          }
        },
        responses: {
          "200": {
            description: "Gợi ý món ăn và phản hồi chat thành công",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/RecommendAIResponse" }
              }
            }
          },
          "401": { $ref: "#/components/schemas/ErrorResponse" },
          "500": { $ref: "#/components/schemas/ErrorResponse" }
        }
      }
    },
    "/functions/v1/meal-logs": {
      get: {
        tags: ["Edge Functions"],
        summary: "Lấy nhật ký bữa ăn theo ngày",
        parameters: [
          { name: "date", in: "query", required: false, schema: { type: "string", format: "date" } }
        ],
        responses: {
          "200": { description: "Danh sách bữa ăn trong ngày" }
        }
      },
      post: {
        tags: ["Edge Functions"],
        summary: "Ghi nhận món ăn vào nhật ký bữa ăn",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["meal_type"],
                properties: {
                  meal_type: { type: "string", enum: ["breakfast", "lunch", "dinner", "snack"] },
                  recipe_id: { type: "string", format: "uuid", description: "Một trong ba: recipe_id / ingredient_id / dish_id" },
                  servings: { type: "number", default: 1.0, description: "Chỉ dùng với recipe_id (0.25-10)" },
                  ingredient_id: { type: "string", format: "uuid" },
                  dish_id: { type: "string", format: "uuid" },
                  amount_g: { type: "number", description: "Bắt buộc khi dùng ingredient_id hoặc dish_id (1-2000)" },
                  date: { type: "string", format: "date" },
                  client_request_id: { type: "string", format: "uuid" }
                }
              }
            }
          }
        },
        responses: {
          "201": { description: "Ghi nhật ký thành công" },
          "200": { description: "Replay kết quả đã ghi trước đó (idempotent)" }
        }
      }
    },
    "/functions/v1/meal-logs/history": {
      get: {
        tags: ["Edge Functions"],
        summary: "Lịch sử dinh dưỡng theo khoảng ngày (tối đa 31 ngày)",
        parameters: [
          { name: "from", in: "query", required: true, schema: { type: "string", format: "date" } },
          { name: "to", in: "query", required: true, schema: { type: "string", format: "date" } }
        ],
        responses: {
          "200": { description: "Tổng hợp dinh dưỡng từng ngày trong khoảng" }
        }
      }
    },
    "/functions/v1/meal-logs/items/{id}": {
      patch: {
        tags: ["Edge Functions"],
        summary: "Sửa khẩu phần / khối lượng món đã ghi (trong 30 ngày)",
        parameters: [
          { name: "id", in: "path", required: true, schema: { type: "string", format: "uuid" } }
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  servings: { type: "number", minimum: 0.25, maximum: 10 },
                  amount_g: { type: "number", minimum: 1, maximum: 2000 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Cập nhật thành công kèm budget mới" },
          "404": { $ref: "#/components/schemas/ErrorResponse" }
        }
      },
      delete: {
        tags: ["Edge Functions"],
        summary: "Xóa 1 món khỏi nhật ký bữa ăn (trong 30 ngày)",
        parameters: [
          { name: "id", in: "path", required: true, schema: { type: "string", format: "uuid" } }
        ],
        responses: {
          "204": { description: "Xóa thành công (idempotent)" }
        }
      }
    },
    "/functions/v1/recipe-review-assist": {
      post: {
        tags: ["Edge Functions"],
        summary: "AI chấm sẵn món cộng đồng chờ duyệt (chỉ admin)",
        description: "Gemini Decision 1: có phải món thật, danh mục, calo hợp lý, dị ứng. Lưu recipes.ai_review. Chỉ tham khảo, không tự duyệt.",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["recipe_id"],
                properties: { recipe_id: { type: "string", format: "uuid" } }
              }
            }
          }
        },
        responses: {
          "200": { description: "ai_review (null khi AI lỗi)" },
          "403": { description: "FORBIDDEN: không phải admin" },
          "404": { description: "RECIPE_NOT_FOUND" },
          "409": { description: "RECIPE_NOT_PENDING" }
        }
      }
    },
    "/rest/v1/rpc/search_recipes": {
      post: {
        tags: ["RPC - Tìm kiếm & Dinh dưỡng"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Tìm kiếm công thức nấu ăn nâng cao có phân trang (RPC)",
        description: "Hỗ trợ phân trang p_page, p_page_size, sắp xếp p_sort, lọc gia_vi_an_kem và trả về total_count.",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_query: { type: "string", nullable: true },
                  p_category: { type: "string", nullable: true },
                  p_is_vegetarian: { type: "boolean", nullable: true },
                  p_min_calories: { type: "number", nullable: true },
                  p_max_calories: { type: "number", nullable: true },
                  p_max_total_time: { type: "integer", nullable: true },
                  p_difficulty: { type: "string", enum: ["easy", "medium"], nullable: true },
                  p_exclude_allergen_ids: { type: "array", items: { type: "integer" }, nullable: true },
                  p_include_condiments: { type: "boolean", default: false },
                  p_sort: { type: "string", enum: ["title_asc", "calories_asc", "calories_desc", "time_asc"], default: "title_asc" },
                  p_page: { type: "integer", default: 1 },
                  p_page_size: { type: "integer", default: 20 },
                  p_limit: { type: "integer", nullable: true },
                  p_offset: { type: "integer", nullable: true }
                }
              }
            }
          }
        },
        responses: {
          "200": {
            description: "Danh sách kết quả tìm kiếm kèm total_count",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/SearchRecipesResponse" }
              }
            }
          }
        }
      }
    },
    "/rest/v1/rpc/search_dishes": {
      post: {
        tags: ["RPC - Tìm kiếm & Dinh dưỡng"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Tìm món ăn sẵn (Bảng TPTP VN 2017) để ghi bữa",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_query: { type: "string", nullable: true, example: "pho" },
                  p_limit: { type: "integer", default: 20 },
                  p_offset: { type: "integer", default: 0 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Danh sách món ăn sẵn (số liệu trên 100g)" }
        }
      }
    },
    "/rest/v1/rpc/search_ingredients": {
      post: {
        tags: ["RPC - Tìm kiếm & Dinh dưỡng"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Tìm nguyên liệu theo tên / nhóm",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_query: { type: "string", nullable: true, example: "thit ga" },
                  p_category_id: { type: "integer", nullable: true },
                  p_is_featured: { type: "boolean", nullable: true },
                  p_limit: { type: "integer", default: 20 },
                  p_offset: { type: "integer", default: 0 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Danh sách nguyên liệu kèm dinh dưỡng trên 100g và allergens" }
        }
      }
    },
    "/rest/v1/rpc/get_ingredient_details": {
      post: {
        tags: ["RPC - Tìm kiếm & Dinh dưỡng"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Xem chi tiết dinh dưỡng, vi chất và dị ứng của 1 nguyên liệu",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_ingredient_id"],
                properties: {
                  p_ingredient_id: { type: "string", format: "uuid" }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "JSON chi tiết macros, minerals, vitamins, allergens" }
        }
      }
    },
    "/rest/v1/rpc/meal_calorie_budget": {
      post: {
        tags: ["RPC - Tìm kiếm & Dinh dưỡng"],
        summary: "Tính ngân sách calo cho bữa sắp ăn (theo phần còn lại hôm nay)",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_meal_type: { type: "string", enum: ["breakfast", "lunch", "dinner", "snack"], default: "lunch" }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "{ meal_type, status, target_kcal, base_kcal, remaining_kcal, daily_kcal }" }
        }
      }
    },
    "/rest/v1/rpc/submit_recipe": {
      post: {
        tags: ["RPC - Cộng đồng"],
        summary: "User gửi / sửa công thức (tự tính dinh dưỡng, chờ admin duyệt)",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_title", "p_category", "p_servings", "p_ingredients", "p_instructions"],
                properties: {
                  p_title: { type: "string", minLength: 3, maxLength: 120 },
                  p_category: { type: "string" },
                  p_servings: { type: "integer", minimum: 1, maximum: 20 },
                  p_ingredients: {
                    type: "array",
                    minItems: 2,
                    maxItems: 40,
                    items: {
                      type: "object",
                      properties: {
                        ingredient_id: { type: "string", format: "uuid" },
                        amount: { type: "number" },
                        unit: { type: "string", enum: ["g", "ml"], default: "g" }
                      }
                    }
                  },
                  p_instructions: {
                    type: "array",
                    minItems: 1,
                    maxItems: 30,
                    items: {
                      type: "object",
                      properties: {
                        title: { type: "string" },
                        description: { type: "string" }
                      }
                    }
                  },
                  p_description: { type: "string", maxLength: 2000, nullable: true },
                  p_prep_time_minutes: { type: "integer", minimum: 0, maximum: 600, default: 15 },
                  p_cook_time_minutes: { type: "integer", minimum: 0, maximum: 600, default: 30 },
                  p_difficulty: { type: "string", enum: ["easy", "medium", "hard"], default: "easy" },
                  p_image_url: { type: "string", nullable: true },
                  p_recipe_id: { type: "string", format: "uuid", nullable: true, description: "Có = sửa + gửi lại món của mình đang pending/rejected" }
                }
              }
            }
          }
        },
        responses: { "200": { description: "{ id, status: pending, calories_per_serving, …, allergens }" } }
      }
    },
    "/rest/v1/rpc/delete_my_recipe": {
      post: {
        tags: ["RPC - Cộng đồng"],
        summary: "Xóa công thức của mình đang ở trạng thái pending / rejected",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_recipe_id"],
                properties: {
                  p_recipe_id: { type: "string", format: "uuid" }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Đã xóa" },
          "204": { description: "Đã xóa" }
        }
      }
    },
    "/rest/v1/rpc/list_community_recipes": {
      post: {
        tags: ["RPC - Cộng đồng"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Danh sách công thức cộng đồng đã duyệt kèm tên tác giả",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_page: { type: "integer", default: 1 },
                  p_page_size: { type: "integer", default: 20 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Danh sách công thức cộng đồng kèm total_count" }
        }
      }
    },
    "/rest/v1/rpc/is_admin": {
      post: {
        tags: ["Admin"],
        security: [{ ApiKeyAuth: [] }],
        summary: "Kiểm tra người dùng hiện tại có quyền admin hay không",
        requestBody: {
          required: false,
          content: {
            "application/json": {
              schema: { type: "object", example: {} }
            }
          }
        },
        responses: {
          "200": { description: "true nếu là admin, false nếu không" }
        }
      }
    },
    "/rest/v1/rpc/admin_list_pending_recipes": {
      post: {
        tags: ["Admin"],
        summary: "Lấy hàng chờ công thức cộng đồng cần duyệt (chỉ admin)",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  p_page: { type: "integer", default: 1 },
                  p_page_size: { type: "integer", default: 20 }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "Danh sách món chờ duyệt kèm ai_review và total_count" }
        }
      }
    },
    "/rest/v1/rpc/admin_review_recipe": {
      post: {
        tags: ["Admin"],
        summary: "Admin duyệt / từ chối công thức (từ chối bắt buộc lý do; p_submitted_at = bản đã xem, lệch → RECIPE_CHANGED)",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_recipe_id", "p_approve", "p_submitted_at"],
                properties: {
                  p_recipe_id: { type: "string", format: "uuid" },
                  p_approve: { type: "boolean" },
                  p_submitted_at: { type: "string", format: "date-time" },
                  p_reason: { type: "string", minLength: 5, maxLength: 500, nullable: true }
                }
              }
            }
          }
        },
        responses: { "200": { description: "{ id, status }" } }
      }
    },
    "/rest/v1/rpc/admin_save_ingredient": {
      post: {
        tags: ["Admin"],
        summary: "Admin thêm mới (p_id = null) hoặc sửa nguyên liệu",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: [
                  "p_name_vi",
                  "p_category_id",
                  "p_calories_per_100g",
                  "p_protein_per_100g",
                  "p_fat_per_100g",
                  "p_carbs_per_100g"
                ],
                properties: {
                  p_id: { type: "string", format: "uuid", nullable: true },
                  p_name_vi: { type: "string", minLength: 2, maxLength: 150 },
                  p_name_en: { type: "string", maxLength: 150, nullable: true },
                  p_category_id: { type: "integer", description: "Khác 15 (nhóm 15 là món ăn sẵn)" },
                  p_calories_per_100g: { type: "number", minimum: 0, maximum: 900 },
                  p_protein_per_100g: { type: "number", minimum: 0, maximum: 100 },
                  p_fat_per_100g: { type: "number", minimum: 0, maximum: 100 },
                  p_carbs_per_100g: { type: "number", minimum: 0, maximum: 100 },
                  p_fiber_per_100g: { type: "number", minimum: 0, maximum: 100, default: 0 },
                  p_sodium_mg: { type: "number", minimum: 0, maximum: 40000, nullable: true },
                  p_edible_portion_pct: { type: "number", minimum: 1, maximum: 100, default: 100 },
                  p_density_g_per_ml: { type: "number", minimum: 0.1, maximum: 3, default: 1 },
                  p_is_featured: { type: "boolean", default: false },
                  p_allergen_ids: { type: "array", items: { type: "integer" }, default: [] }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "{ id, code }" }
        }
      }
    },
    "/rest/v1/rpc/admin_set_ingredient_active": {
      post: {
        tags: ["Admin"],
        summary: "Admin bật / tắt trạng thái hoạt động của nguyên liệu",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_id", "p_active"],
                properties: {
                  p_id: { type: "string", format: "uuid" },
                  p_active: { type: "boolean" }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "{ id, is_active }" }
        }
      }
    },
    "/rest/v1/rpc/admin_delete_ingredient": {
      post: {
        tags: ["Admin"],
        summary: "Admin xóa nguyên liệu (nếu đã được tham chiếu sẽ chuyển sang vô hiệu hóa)",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["p_id"],
                properties: {
                  p_id: { type: "string", format: "uuid" }
                }
              }
            }
          }
        },
        responses: {
          "200": { description: "{ id, action: 'deleted' | 'deactivated' }" }
        }
      }
    }
  }
};

// Hàm chuyển đổi đơn giản Object -> YAML cho OpenAPI (tránh phụ thuộc thư viện)
function objectToYaml(obj, indent = 0) {
  const pad = ' '.repeat(indent);
  if (obj === null || obj === undefined) return 'null\n';
  if (typeof obj === 'string') {
    if (
      obj === '' ||
      obj.includes('\n') ||
      obj.includes(':') ||
      obj.includes('#') ||
      obj.includes('"') ||
      obj.includes("'") ||
      /^[\{\[\*\&\!\@\%\-\>\|]/.test(obj) ||
      /^(true|false|null|~)$/i.test(obj)
    ) {
      return JSON.stringify(obj) + '\n';
    }
    return obj + '\n';
  }
  if (typeof obj === 'number' || typeof obj === 'boolean') {
    return String(obj) + '\n';
  }
  if (Array.isArray(obj)) {
    if (obj.length === 0) return '[]\n';
    return '\n' + obj.map(item => {
      const child = objectToYaml(item, indent + 2);
      if (typeof item === 'object' && item !== null && !Array.isArray(item)) {
        const lines = child.trim().split('\n');
        return `${pad}- ${lines[0]}\n` + lines.slice(1).map(l => `${pad}  ${l}`).join('\n') + (lines.length > 1 ? '\n' : '');
      }
      return `${pad}- ${child.trim()}\n`;
    }).join('');
  }
  if (typeof obj === 'object') {
    const keys = Object.keys(obj);
    if (keys.length === 0) return '{}\n';
    return (indent === 0 ? '' : '\n') + keys.map(key => {
      const val = obj[key];
      const valYaml = objectToYaml(val, indent + 2);
      if (typeof val === 'object' && val !== null) {
        return `${pad}${key}:${valYaml.endsWith('\n') ? valYaml : valYaml + '\n'}`;
      } else {
        return `${pad}${key}: ${valYaml.trim()}\n`;
      }
    }).join('');
  }
  return String(obj) + '\n';
}

function buildScalarHtml() {
  return `<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Elytra API Reference (Scalar)</title>
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif; }
    .auth-bar {
      min-height: 52px;
      padding: 8px 16px;
      background: #111827;
      color: #f9fafb;
      border-bottom: 1px solid #374151;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
      font-size: 13px;
    }
    .auth-brand { font-weight: 600; color: #34d399; white-space: nowrap; }
    .auth-controls { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
    .auth-bar input {
      height: 32px;
      padding: 0 10px;
      border-radius: 6px;
      border: 1px solid #374151;
      background: #1f2937;
      color: #f9fafb;
      font-size: 13px;
      outline: none;
    }
    .auth-bar input:focus { border-color: #34d399; }
    .auth-bar button {
      height: 32px;
      padding: 0 12px;
      border-radius: 6px;
      border: none;
      background: #10b981;
      color: #06281e;
      font-weight: 600;
      font-size: 13px;
      cursor: pointer;
    }
    .auth-bar button:disabled { opacity: 0.6; cursor: wait; }
    .auth-bar button.logout-btn { background: #374151; color: #f9fafb; }
    .auth-badge {
      padding: 4px 10px;
      border-radius: 999px;
      background: #064e3b;
      color: #a7f3d0;
      font-weight: 500;
    }
    .auth-error { color: #f87171; font-size: 12px; }
    .hidden { display: none !important; }
  </style>
</head>
<body>
  <header class="auth-bar">
    <span class="auth-brand">Elytra API Docs</span>
    <form id="login-form" class="auth-controls">
      <input id="login-email" type="email" placeholder="Email" required autocomplete="username" />
      <input id="login-password" type="password" placeholder="Mật khẩu" required autocomplete="current-password" />
      <button id="login-btn" type="submit">Đăng nhập &amp; tự điền Token</button>
    </form>
    <div id="session-box" class="auth-controls hidden">
      <span id="session-badge" class="auth-badge"></span>
      <button id="logout-btn" type="button" class="logout-btn">Đăng xuất</button>
    </div>
    <span id="auth-error" class="auth-error hidden"></span>
  </header>

  <div id="scalar-app"></div>

  <script src="https://cdn.jsdelivr.net/npm/@scalar/api-reference"></script>
  <script>
    const SUPABASE_URL = ${JSON.stringify(SUPABASE_URL)};
    const API_KEY = ${JSON.stringify(SUPABASE_PUBLISHABLE_KEY)};
    const STORAGE_TOKEN_KEY = 'elytra_scalar_access_token';
    const STORAGE_EMAIL_KEY = 'elytra_scalar_user_email';

    const loginForm = document.getElementById('login-form');
    const loginEmail = document.getElementById('login-email');
    const loginPassword = document.getElementById('login-password');
    const loginBtn = document.getElementById('login-btn');
    const sessionBox = document.getElementById('session-box');
    const sessionBadge = document.getElementById('session-badge');
    const logoutBtn = document.getElementById('logout-btn');
    const authError = document.getElementById('auth-error');
    const scalarRoot = document.getElementById('scalar-app');

    let scalarInstance = null;

    function readStorage(key) {
      try { return localStorage.getItem(key) || ''; } catch { return ''; }
    }
    function writeStorage(key, val) {
      try {
        if (val) localStorage.setItem(key, val);
        else localStorage.removeItem(key);
      } catch {}
    }

    function showError(msg) {
      if (!msg) {
        authError.textContent = '';
        authError.classList.add('hidden');
      } else {
        authError.textContent = msg;
        authError.classList.remove('hidden');
      }
    }

    function mountScalar(token) {
      if (scalarInstance && typeof scalarInstance.destroy === 'function') {
        scalarInstance.destroy();
      }
      scalarRoot.innerHTML = '';
      scalarInstance = Scalar.createApiReference('#scalar-app', {
        url: './openapi.json',
        proxyUrl: '',
        defaultHttpClient: { targetKey: 'shell', clientKey: 'curl' },
        authentication: {
          preferredSecurityScheme: ['BearerAuth', 'ApiKeyAuth'],
          securitySchemes: {
            ApiKeyAuth: { value: API_KEY },
            BearerAuth: { token: token || '' }
          }
        }
      });
    }

    function syncAuthUi() {
      const savedToken = readStorage(STORAGE_TOKEN_KEY);
      const savedEmail = readStorage(STORAGE_EMAIL_KEY);
      if (savedToken) {
        loginForm.classList.add('hidden');
        sessionBox.classList.remove('hidden');
        sessionBadge.textContent = 'Đã đăng nhập: ' + (savedEmail || 'Elytra User');
      } else {
        sessionBox.classList.add('hidden');
        loginForm.classList.remove('hidden');
      }
      mountScalar(savedToken);
    }

    loginForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      showError('');
      loginBtn.disabled = true;
      try {
        const res = await fetch(SUPABASE_URL + '/auth/v1/token?grant_type=password', {
          method: 'POST',
          headers: {
            'apikey': API_KEY,
            'Content-Type': 'application/json'
          },
          body: JSON.stringify({
            email: loginEmail.value.trim(),
            password: loginPassword.value
          })
        });
        const data = await res.json().catch(() => ({}));
        if (!res.ok || !data.access_token) {
          throw new Error(data.error_description || data.msg || data.message || 'Đăng nhập thất bại');
        }
        const email = (data.user && data.user.email) || loginEmail.value.trim();
        writeStorage(STORAGE_TOKEN_KEY, data.access_token);
        writeStorage(STORAGE_EMAIL_KEY, email);
        loginPassword.value = '';
        syncAuthUi();
      } catch (err) {
        showError(err && err.message ? err.message : 'Lỗi kết nối');
      } finally {
        loginBtn.disabled = false;
      }
    });

    logoutBtn.addEventListener('click', () => {
      showError('');
      writeStorage(STORAGE_TOKEN_KEY, '');
      writeStorage(STORAGE_EMAIL_KEY, '');
      syncAuthUi();
    });

    syncAuthUi();
  </script>
</body>
</html>
`;
}

function main() {
  console.log('Generating Elytra OpenAPI Specification & Release Bundle...');

  if (!fs.existsSync(OUTPUT_DIR)) {
    fs.mkdirSync(OUTPUT_DIR, { recursive: true });
  }

  // 1. Ghi openapi.json
  const jsonPath = path.join(OUTPUT_DIR, 'openapi.json');
  fs.writeFileSync(jsonPath, JSON.stringify(openApiSpec, null, 2), 'utf8');
  console.log(`[OK] Generated: ${jsonPath}`);

  // 2. Ghi openapi.yaml
  const yamlPath = path.join(OUTPUT_DIR, 'openapi.yaml');
  const yamlContent = objectToYaml(openApiSpec);
  fs.writeFileSync(yamlPath, yamlContent, 'utf8');
  console.log(`[OK] Generated: ${yamlPath}`);

  // 3. Sao chép api-contract.md sang dist/api
  const contractSrc = path.join(DOCS_DIR, 'api-contract.md');
  const contractDest = path.join(OUTPUT_DIR, 'api-contract.md');
  if (fs.existsSync(contractSrc)) {
    fs.copyFileSync(contractSrc, contractDest);
    console.log(`[OK] Copied: ${contractDest}`);
  }

  // 4. Ghi index.html (Scalar API Reference + quick login)
  const htmlPath = path.join(OUTPUT_DIR, 'index.html');
  fs.writeFileSync(htmlPath, buildScalarHtml(), 'utf8');
  console.log(`[OK] Generated: ${htmlPath}`);

  // 5. Tạo Release Manifest
  const manifest = {
    release_name: `Elytra API Spec v${openApiSpec.info.version}`,
    version: openApiSpec.info.version,
    generated_at: new Date().toISOString(),
    files: [
      "openapi.json",
      "openapi.yaml",
      "api-contract.md",
      "index.html"
    ]
  };
  fs.writeFileSync(path.join(OUTPUT_DIR, 'release-manifest.json'), JSON.stringify(manifest, null, 2), 'utf8');
  console.log('[OK] Generated release-manifest.json');

  console.log('\nAll API assets prepared successfully in dist/api/');
}

main();
