{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveGeneric #-}

import Web.Scotty
import Data.Aeson (FromJSON, ToJSON)
import GHC.Generics
import Data.IORef
import Network.Wai.Middleware.Cors
import Network.HTTP.Types.Status (status400, status404) -- nuevo
import Data.Char (isDigit, isSpace, isAlpha)
import Data.Time (getCurrentTime, utctDay, toGregorian)
import Debug.Trace (trace)

-- Producto
data Product = Product
  { productId :: Int
  , name :: String
  , price :: Double
  , imageUrl :: String
  } deriving (Show, Generic)

instance ToJSON Product
instance FromJSON Product

-- NUEVO: Request para validar tarjeta
data CardValidationRequest = CardValidationRequest
  { cardNumber :: String
  , cardHolder :: String
  , expMonth   :: Int
  , expYear    :: Int
  , cvv        :: String
  } deriving (Show, Generic)

instance FromJSON CardValidationRequest

-- NUEVO: Response de validación
data CardValidationResponse = CardValidationResponse
  { valid   :: Bool
  , message :: String
  } deriving (Show, Generic)

instance ToJSON CardValidationResponse

-- Helpers de validación
normalizeYear :: Int -> Int
normalizeYear y = if y < 100 then 2000 + y else y

isValidLuhn :: String -> Bool
isValidLuhn digits =
  let nums = map (\c -> fromEnum c - fromEnum '0') (reverse digits)
      step i n =
        if odd i
          then let x = n * 2 in if x > 9 then x - 9 else x
          else n
      --total = sum (zipWith step [0..] nums)
      debugVals = zipWith step [0..] nums
      total = sum debugVals
  --in not (null digits) && total `mod` 10 == 0
  in trace ("debugVals=" ++ show debugVals ++ ", total=" ++ show total) $
     not (null digits) && total `mod` 10 == 0

isExpired :: Int -> Int -> Int -> Int -> Bool
isExpired currentYear currentMonth m y =
  let y' = normalizeYear y
  in y' < currentYear || (y' == currentYear && m < currentMonth)

isValidCvv :: String -> Bool
isValidCvv x = all isDigit x && length x == 3

trim :: String -> String
trim = f . f
  where f = reverse . dropWhile isSpace

isValidCardHolder :: String -> Bool
isValidCardHolder holder =
  let h = trim holder
      allowed c = isAlpha c || isSpace c || c == '-' || c == '\''
  in not (null h)
     && length h >= 3
     && length (words h) >= 2
     && all allowed h

-- Carrito
type Cart = [Product] --Cart pasa a ser una "[Product]" lista de productos

main :: IO ()
main = do
  cartRef <- newIORef ([] :: Cart)

  scotty 3000 $ do
    
    middleware $ cors $ const $ Just CorsResourcePolicy
      { corsOrigins = Nothing -- allow all origins
      , corsMethods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
      , corsRequestHeaders = ["Content-Type", "Authorization"]
      , corsExposedHeaders = Nothing
      , corsMaxAge = Just 3600
      , corsVaryOrigin = False
      , corsRequireOrigin = False
      , corsIgnoreFailures = False
      }

    -- Productos fijos
    get "/products" $ do
      json
        [ Product 1 "Laptop" 1000 "https://cdn5.coppel.com/pm/2477753-1.jpg"
        , Product 2 "Mouse" 25 "https://http2.mlstatic.com/D_NQ_NP_901163-MLA94018694820_102025-O.webp"
        , Product 3 "Teclado" 50 "https://encrypted-tbn0.gstatic.com/shopping?q=tbn:ANd9GcRSDPB3ZrM2KAHz6CBjx2CKuNLB8RL0nMh-JhQ0mRb8-EcZ_p078q8TpV0mUNFN1PU90TuzRuih_uQZY6r10aa9hP99at59wMDPWFt4L1Xk_SLPolW2XcPRA8RQTYurlxMUJCnL9MBqGQ&usqp=CAc"
        ]

    -- Ver carrito
    get "/cart" $ do
      cart <- liftIO $ readIORef cartRef
      json cart

    -- Agregar al carrito
    post "/cart/add" $ do
      newProduct <- jsonData :: ActionM Product
      liftIO $ modifyIORef cartRef (\cart -> newProduct : cart)
      text "Producto agregado"

    -- Quitar producto por id
    post "/cart/remove/:id" $ do
      idParam <- pathParam "id"
      liftIO $ modifyIORef cartRef
        (filter (\p -> productId p /= idParam))
      text "Producto eliminado"
    
     -- NUEVO: Vaciar carrito
    post "/cart/clear" $ do
      liftIO $ writeIORef cartRef []
      text "Carrito vaciado"

    -- NUEVO: Aplicar descuento a un producto del carrito por id y porcentaje
    -- Ejemplo: POST /cart/discount/2/15  (15%)
    post "/cart/discount/:id" $ do
      idParam <- pathParam "id" :: ActionM Int
      percent <- queryParam "percent" :: ActionM Double

      if percent < 0 || percent > 100
        then do
          status status400
          text "El porcentaje debe estar entre 0 y 100"
        else do
          cart <- liftIO $ readIORef cartRef
          case break (\p -> productId p == idParam) cart of
            (_, []) -> do
              status status404
              text "Producto no encontrado en el carrito"
            (before, p:after) -> do
              let discounted =
                    p { price = price p * (1 - percent / 100) }
              liftIO $ writeIORef cartRef (before ++ (discounted : after))
              json discounted

    -- Total
    get "/cart/total" $ do
      cart <- liftIO $ readIORef cartRef
      let total = sum (map price cart)
      json total

    -- NUEVO: Validar tarjeta de crédito
    post "/payment/validate-card" $ do
      payload <- jsonData :: ActionM CardValidationRequest
      now <- liftIO getCurrentTime
      let (cy, cm, _) = toGregorian (utctDay now)
          currentYear = fromInteger cy
          currentMonth = cm

          holderOk = isValidCardHolder (cardHolder payload)
          digits = filter isDigit (cardNumber payload)

          numberLenOk = length digits >= 13 && length digits <= 19
          luhnOk = isValidLuhn digits
          monthOk = expMonth payload >= 1 && expMonth payload <= 12
          expOk = monthOk && not (isExpired currentYear currentMonth (expMonth payload) (expYear payload))
          cvvOk = isValidCvv (cvv payload)

          errorMessage
            | not holderOk   = "El nombre del titular es inválido. Usa nombre y apellido."
            | not numberLenOk = "El número de tarjeta debe tener entre 13 y 19 dígitos."
            | not luhnOk     = "El número de tarjeta no es válido."
            | not monthOk    = "El mes de expiración debe estar entre 1 y 12."
            | not expOk      = "La tarjeta está vencida."
            | not cvvOk      = "El CVV es inválido. Debe tener 3 dígitos."
            | otherwise      = ""

      if null errorMessage
        then json $ CardValidationResponse True "Tarjeta válida"
        else do
          status status400
          json $ CardValidationResponse False errorMessage